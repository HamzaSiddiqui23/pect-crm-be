# frozen_string_literal: true

class ActivitiesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_activity, only: [:show, :update, :destroy]

  # GET /activities
  # GET /activities?account_id=1
  # GET /activities?opportunity_id=1
  # GET /activities?contact_id=1
  # GET /activities?lead_id=1
  def index
    @activities = Activity.all.recent.includes(:user, :contact, :email, :account, :opportunity, :lead, :activityable)
    
    # Filters
    @activities = @activities.where(account_id: params[:account_id]) if params[:account_id].present?
    @activities = @activities.where(opportunity_id: params[:opportunity_id]) if params[:opportunity_id].present?
    @activities = @activities.where(contact_id: params[:contact_id]) if params[:contact_id].present?
    @activities = @activities.where(lead_id: params[:lead_id]) if params[:lead_id].present?
    @activities = @activities.where(activity_type: params[:activity_type]) if params[:activity_type].present?
    
    # Filter by activityable if provided
    if params[:activityable_type].present? && params[:activityable_id].present?
      @activities = @activities.where(
        activityable_type: params[:activityable_type],
        activityable_id: params[:activityable_id]
      )
    end
    
    # Pagination
    page = params[:page].to_i > 0 ? params[:page].to_i : 1
    per_page = [params[:per_page].to_i, 100].min
    per_page = 25 if per_page < 1
    offset = (page - 1) * per_page
    
    total_count = @activities.count
    @activities = @activities.limit(per_page).offset(offset)
    
    render json: {
      data: @activities.map { |activity| activity_json(activity) },
      pagination: {
        page: page,
        per_page: per_page,
        total_count: total_count,
        total_pages: (total_count.to_f / per_page).ceil
      }
    }
  end

  # GET /activities/:id
  def show
    render json: activity_json(@activity)
  end

  # POST /activities
  def create
    @activity = Activity.new(activity_params)
    @activity.user = current_user
    
    if @activity.save
      render json: activity_json(@activity), status: :created
    else
      render json: { errors: @activity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /activities/:id
  def update
    if @activity.update(activity_params)
      render json: activity_json(@activity)
    else
      render json: { errors: @activity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /activities/:id
  def destroy
    @activity.destroy
    head :no_content
  end

  private

  def set_activity
    @activity = Activity.find(params[:id])
  end

  def activity_params
    params.require(:activity).permit(
      :activity_type,
      :subject,
      :body,
      :occurred_at,
      :account_id,
      :opportunity_id,
      :contact_id,
      :lead_id,
      :activityable_type,
      :activityable_id
    )
  end

  def activity_json(activity)
    json = {
      id: activity.id,
      activity_type: activity.activity_type,
      subject: activity.subject,
      body: activity.body,
      occurred_at: activity.occurred_at,
      user: {
        id: activity.user.id,
        name: activity.user.name,
        email: activity.user.email
      },
      account_id: activity.account_id,
      account: activity.account ? { id: activity.account.id, name: activity.account.name } : nil,
      opportunity_id: activity.opportunity_id,
      opportunity: activity.opportunity ? { id: activity.opportunity.id, name: activity.opportunity.name } : nil,
      contact_id: activity.contact_id,
      contact: activity.contact ? {
        id: activity.contact.id,
        first_name: activity.contact.first_name,
        last_name: activity.contact.last_name,
        email: activity.contact.email
      } : nil,
      lead_id: activity.lead_id,
      lead: activity.lead ? {
        id: activity.lead.id,
        first_name: activity.lead.first_name,
        last_name: activity.lead.last_name,
        email: activity.lead.email,
        company_name: activity.lead.company_name
      } : nil,
      activityable_type: activity.activityable_type,
      activityable_id: activity.activityable_id,
      activityable: activity.activityable ? {
        id: activity.activityable.id,
        type: activity.activityable.class.name,
        name: activity.activityable.respond_to?(:name) ? activity.activityable.name : nil,
        email: activity.activityable.respond_to?(:email) ? activity.activityable.email : nil
      } : nil,
      email: activity.email ? {
        id: activity.email.id,
        message_id: activity.email.message_id,
        from_email: activity.email.from_email,
        to_emails: activity.email.to_emails || [],
        cc_emails: activity.email.cc_emails || [],
        bcc_emails: activity.email.bcc_emails || [],
        direction: activity.email.direction,
        thread_id: activity.email.thread_id,
        subject: activity.email.subject || activity.email.html_body || activity.email.text_body,
        body: activity.email.html_body || activity.email.text_body
      } : nil,
      created_at: activity.created_at,
      updated_at: activity.updated_at
    }
    json
  end
end
