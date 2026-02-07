# frozen_string_literal: true

class LeadsController < ApplicationController
  include ActiveStorageHelper

  before_action :authenticate_user!
  before_action :set_lead, only: [:show, :update, :destroy, :convert_to_account, :attach_files, :remove_attachment]

  # GET /leads
  # GET /leads?status=new&owner_id=1&search=term&page=1&per_page=25
  def index
    @leads = Lead.all.includes(:owner, :created_by).order(created_at: :desc)
    
    # Filters
    @leads = @leads.where(status: params[:status]) if params[:status].present?
    @leads = @leads.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    # Search filter
    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @leads = @leads.where(
        "first_name ILIKE ? OR last_name ILIKE ? OR company_name ILIKE ? OR email ILIKE ?",
        search_term, search_term, search_term, search_term
      )
    end
    
    # Pagination
    page = params[:page].to_i > 0 ? params[:page].to_i : 1
    per_page = [params[:per_page].to_i, 100].min
    per_page = 25 if per_page < 1
    offset = (page - 1) * per_page
    
    total_count = @leads.count
    @leads = @leads.limit(per_page).offset(offset)
    
    render json: {
      data: @leads.map { |lead| lead_json(lead) },
      pagination: {
        page: page,
        per_page: per_page,
        total_count: total_count,
        total_pages: (total_count.to_f / per_page).ceil
      }
    }
  end

  # GET /leads/:id
  def show
    render json: lead_json(@lead)
  end

  # POST /leads
  def create
    @lead = Lead.new(lead_params)
    @lead.created_by = current_user
    
    if @lead.save
      render json: lead_json(@lead), status: :created
    else
      render json: { errors: @lead.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /leads/:id
  def update
    if @lead.update(lead_params)
      render json: lead_json(@lead)
    else
      render json: { errors: @lead.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /leads/:id
  def destroy
    @lead.destroy
    head :no_content
  end

  # POST /leads/:id/attach_files
  def attach_files
    if params[:signed_ids].present?
      signed_ids = params[:signed_ids].is_a?(Array) ? params[:signed_ids] : [params[:signed_ids]]
      signed_ids.each do |signed_id|
        blob = ActiveStorage::Blob.find_signed(signed_id)
        @lead.attachments.attach(blob) if blob
      end
      render json: lead_json(@lead)
    else
      render json: { errors: ['No signed_ids provided'] }, status: :unprocessable_entity
    end
  end

  # DELETE /leads/:id/attachments/:attachment_id
  def remove_attachment
    attachment = @lead.attachments.find(params[:attachment_id])
    attachment.purge
    render json: lead_json(@lead)
  rescue ActiveRecord::RecordNotFound
    render json: { errors: ['Attachment not found'] }, status: :not_found
  end

  # POST /leads/:id/convert_to_account
  def convert_to_account
    if @lead.converted_to_account_id.present?
      render json: { errors: ['Lead has already been converted to an account'] }, status: :unprocessable_entity
      return
    end

    ActiveRecord::Base.transaction do
      # Create account from lead data
      account = Account.create!(
        name: @lead.company_name.presence || "#{@lead.first_name} #{@lead.last_name}".strip,
        industry: @lead.industry,
        website: @lead.website,
        email: @lead.email,
        phone: @lead.phone,
        street_address: @lead.street_address,
        city: @lead.city,
        state: @lead.state,
        postal_code: @lead.postal_code,
        country: @lead.country,
        notes: @lead.notes,
        company_size: @lead.company_size,
        potential_projects: @lead.potential_projects,
        potential_project_value: @lead.potential_project_value,
        converted_from_lead: @lead,
        owner: @lead.owner
      )

      # Create contact from lead personal info
      if @lead.first_name.present? || @lead.last_name.present?
        Contact.create!(
          first_name: @lead.first_name.presence || 'Unknown',
          last_name: @lead.last_name.presence || 'Contact',
          email: @lead.email,
          phone: @lead.phone,
          account: account,
          owner: @lead.owner
        )
      end

      # Update lead
      @lead.update!(
        status: :converted,
        converted_at: Time.current,
        converted_to_account: account
      )

      render json: {
        lead: lead_json(@lead.reload),
        account: {
          id: account.id,
          name: account.name
        }
      }, status: :ok
    end
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  rescue StandardError => e
    render json: { errors: [e.message] }, status: :unprocessable_entity
  end

  private

  def set_lead
    @lead = Lead.find(params[:id])
  end

  def lead_params
    params.require(:lead).permit(:first_name, :last_name, :company_name, :email, :phone, :source, :status, :notes, :owner_id, :website, :street_address, :city, :state, :postal_code, :country, :company_size, :industry, :potential_projects, :potential_project_value, attachments: [])
  end

  def lead_json(lead)
    {
      id: lead.id,
      first_name: lead.first_name,
      last_name: lead.last_name,
      company_name: lead.company_name,
      email: lead.email,
      phone: lead.phone,
      source: lead.source,
      status: lead.status,
      notes: lead.notes,
      website: lead.website,
      street_address: lead.street_address,
      city: lead.city,
      state: lead.state,
      postal_code: lead.postal_code,
      country: lead.country,
      company_size: lead.company_size,
      industry: lead.industry,
      potential_projects: lead.potential_projects,
      potential_project_value: lead.potential_project_value,
      converted_at: lead.converted_at,
      converted_to_account_id: lead.converted_to_account_id,
      created_by_id: lead.created_by_id,
      owner_id: lead.owner_id,
      owner: lead.owner ? { id: lead.owner.id, name: lead.owner.name, email: lead.owner.email } : nil,
      attachments: attachments_info(lead.attachments),
      created_at: lead.created_at,
      updated_at: lead.updated_at
    }
  end
end
