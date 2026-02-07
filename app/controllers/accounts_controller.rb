# frozen_string_literal: true

class AccountsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_account, only: [:show, :update, :destroy, :attach_files, :remove_attachment, :upload_logo, :remove_logo]

  # GET /accounts
  # GET /accounts?status=customer&owner_id=1&industry=tech&search=term&page=1&per_page=25
  def index
    @accounts = Account.all.includes(:owner).order(:name)
    
    # Filters
    @accounts = @accounts.where(status: params[:status]) if params[:status].present?
    @accounts = @accounts.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    @accounts = @accounts.where(industry: params[:industry]) if params[:industry].present?
    
    # Search filter
    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @accounts = @accounts.where(
        "name ILIKE ? OR email ILIKE ?",
        search_term, search_term
      )
    end
    
    # Pagination
    page = params[:page].to_i > 0 ? params[:page].to_i : 1
    per_page = [params[:per_page].to_i, 100].min
    per_page = 25 if per_page < 1
    offset = (page - 1) * per_page
    
    total_count = @accounts.count
    @accounts = @accounts.limit(per_page).offset(offset)
    
    render json: {
      data: @accounts.map { |account| account_json(account) },
      pagination: {
        page: page,
        per_page: per_page,
        total_count: total_count,
        total_pages: (total_count.to_f / per_page).ceil
      }
    }
  end

  # GET /accounts/:id
  def show
    render json: account_json(@account)
  end

  # POST /accounts
  def create
    @account = Account.new(account_params)
    
    if @account.save
      render json: account_json(@account), status: :created
    else
      render json: { errors: @account.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /accounts/:id
  def update
    if @account.update(account_params)
      render json: account_json(@account)
    else
      render json: { errors: @account.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /accounts/:id
  def destroy
    @account.destroy
    head :no_content
  end

  # POST /accounts/:id/attach_files
  def attach_files
    if params[:signed_ids].present?
      signed_ids = params[:signed_ids].is_a?(Array) ? params[:signed_ids] : [params[:signed_ids]]
      signed_ids.each do |signed_id|
        blob = ActiveStorage::Blob.find_signed(signed_id)
        @account.attachments.attach(blob) if blob
      end
      render json: account_json(@account)
    else
      render json: { errors: ['No signed_ids provided'] }, status: :unprocessable_entity
    end
  end

  # DELETE /accounts/:id/attachments/:attachment_id
  def remove_attachment
    attachment = @account.attachments.find(params[:attachment_id])
    attachment.purge
    render json: account_json(@account)
  rescue ActiveRecord::RecordNotFound
    render json: { errors: ['Attachment not found'] }, status: :not_found
  end

  # POST /accounts/:id/upload_logo
  def upload_logo
    if params[:signed_id].present?
      blob = ActiveStorage::Blob.find_signed(params[:signed_id])
      @account.logo.attach(blob) if blob
      render json: account_json(@account)
    else
      render json: { errors: ['No signed_id provided'] }, status: :unprocessable_entity
    end
  end

  # DELETE /accounts/:id/remove_logo
  def remove_logo
    @account.logo.purge if @account.logo.attached?
    render json: account_json(@account)
  end

  private

  def set_account
    @account = Account.find(params[:id])
  end

  def account_params
    params.require(:account).permit(:name, :industry, :website, :email, :phone, :street_address, :city, :state, :postal_code, :country, :notes, :converted_from_lead_id, :owner_id, :company_size, :potential_projects, :potential_project_value, :status, :logo, attachments: [])
  end

  def account_json(account)
    {
      id: account.id,
      name: account.name,
      industry: account.industry,
      website: account.website,
      email: account.email,
      phone: account.phone,
      street_address: account.street_address,
      city: account.city,
      state: account.state,
      postal_code: account.postal_code,
      country: account.country,
      notes: account.notes,
      company_size: account.company_size,
      potential_projects: account.potential_projects,
      potential_project_value: account.potential_project_value,
      status: account.status,
      converted_from_lead_id: account.converted_from_lead_id,
      owner_id: account.owner_id,
      owner: account.owner ? { id: account.owner.id, name: account.owner.name, email: account.owner.email } : nil,
      logo: account.logo.attached? ? {
        id: account.logo.id,
        filename: account.logo.filename.to_s,
        content_type: account.logo.content_type,
        byte_size: account.logo.byte_size,
        url: file_url(account.logo),
        thumbnail_url: image_variant_url(account.logo, :thumbnail),
        created_at: account.logo.created_at
      } : nil,
      attachments: attachments_info(account.attachments),
      created_at: account.created_at,
      updated_at: account.updated_at
    }
  end
end
