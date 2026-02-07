# frozen_string_literal: true

class OpportunitiesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_opportunity, only: [:show, :update, :destroy, :attach_files, :remove_attachment]

  # GET /opportunities
  # GET /opportunities?account_id=1&stage=prospecting&owner_id=1&search=term&page=1&per_page=25
  def index
    @opportunities = Opportunity.all.includes(:account, :owner, :main_contact).order(created_at: :desc)
    
    # Filters
    if params[:account_id].present?
      account = Account.find(params[:account_id])
      @opportunities = account.opportunities.includes(:account, :owner, :main_contact).order(created_at: :desc)
    end
    @opportunities = @opportunities.where(stage: params[:stage]) if params[:stage].present?
    @opportunities = @opportunities.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    # Search filter
    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @opportunities = @opportunities.where("name ILIKE ?", search_term)
    end
    
    # Pagination
    page = params[:page].to_i > 0 ? params[:page].to_i : 1
    per_page = [params[:per_page].to_i, 100].min
    per_page = 25 if per_page < 1
    offset = (page - 1) * per_page
    
    total_count = @opportunities.count
    @opportunities = @opportunities.limit(per_page).offset(offset)
    
    render json: {
      data: @opportunities.map { |opportunity| opportunity_json(opportunity) },
      pagination: {
        page: page,
        per_page: per_page,
        total_count: total_count,
        total_pages: (total_count.to_f / per_page).ceil
      }
    }
  end

  # GET /opportunities/:id
  def show
    render json: opportunity_json(@opportunity)
  end

  # POST /opportunities
  def create
    @opportunity = Opportunity.new(opportunity_params)
    @opportunity.owner = current_user if @opportunity.owner.nil? # Set current user as owner if not specified
    
    if @opportunity.save
      render json: opportunity_json(@opportunity), status: :created
    else
      render json: { errors: @opportunity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /opportunities/:id
  def update
    if @opportunity.update(opportunity_params)
      render json: opportunity_json(@opportunity)
    else
      render json: { errors: @opportunity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /opportunities/:id
  def destroy
    @opportunity.destroy
    head :no_content
  end

  # POST /opportunities/:id/attach_files
  def attach_files
    if params[:signed_ids].present?
      signed_ids = params[:signed_ids].is_a?(Array) ? params[:signed_ids] : [params[:signed_ids]]
      signed_ids.each do |signed_id|
        blob = ActiveStorage::Blob.find_signed(signed_id)
        @opportunity.attachments.attach(blob) if blob
      end
      render json: opportunity_json(@opportunity)
    else
      render json: { errors: ['No signed_ids provided'] }, status: :unprocessable_entity
    end
  end

  # DELETE /opportunities/:id/attachments/:attachment_id
  def remove_attachment
    attachment = @opportunity.attachments.find(params[:attachment_id])
    attachment.purge
    render json: opportunity_json(@opportunity)
  rescue ActiveRecord::RecordNotFound
    render json: { errors: ['Attachment not found'] }, status: :not_found
  end

  private

  def set_opportunity
    @opportunity = Opportunity.includes(:account, :owner, :main_contact).find(params[:id])
  end

  def opportunity_params
    params.require(:opportunity).permit(
      :name,
      :account_id,
      :stage,
      :estimated_value,
      :probability,
      :close_date,
      :location,
      :project_type,
      :number_of_projects,
      :description,
      :notes,
      :main_contact_id,
      :owner_id,
      attachments: []
    )
  end

  def opportunity_json(opportunity)
    {
      id: opportunity.id,
      name: opportunity.name,
      account_id: opportunity.account_id,
      account: opportunity.account ? { id: opportunity.account.id, name: opportunity.account.name } : nil,
      stage: opportunity.stage,
      estimated_value: opportunity.estimated_value,
      probability: opportunity.probability,
      close_date: opportunity.close_date,
      location: opportunity.location,
      project_type: opportunity.project_type,
      number_of_projects: opportunity.number_of_projects,
      description: opportunity.description,
      notes: opportunity.notes,
      main_contact_id: opportunity.main_contact_id,
      main_contact: opportunity.main_contact ? {
        id: opportunity.main_contact.id,
        first_name: opportunity.main_contact.first_name,
        last_name: opportunity.main_contact.last_name,
        email: opportunity.main_contact.email
      } : nil,
      owner_id: opportunity.owner_id,
      owner: opportunity.owner ? {
        id: opportunity.owner.id,
        name: opportunity.owner.name,
        email: opportunity.owner.email
      } : nil,
      attachments: attachments_info(opportunity.attachments),
      last_contacted_at: opportunity.last_contacted_at,
      created_at: opportunity.created_at,
      updated_at: opportunity.updated_at
    }
  end
end
