# frozen_string_literal: true

class ContactsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_contact, only: [:show, :update, :destroy]

  # GET /contacts
  # GET /contacts?account_id=1&owner_id=1&search=term&page=1&per_page=25
  def index
    @contacts = Contact.all.includes(:account, :owner).order(:first_name, :last_name)
    
    # Filters
    if params[:account_id].present?
      account = Account.find(params[:account_id])
      @contacts = account.contacts.includes(:account, :owner).order(:first_name, :last_name)
    end
    @contacts = @contacts.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    # Search filter
    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @contacts = @contacts.where(
        "first_name ILIKE ? OR last_name ILIKE ? OR email ILIKE ?",
        search_term, search_term, search_term
      )
    end
    
    # Pagination
    page = params[:page].to_i > 0 ? params[:page].to_i : 1
    per_page = [params[:per_page].to_i, 100].min
    per_page = 25 if per_page < 1
    offset = (page - 1) * per_page
    
    total_count = @contacts.count
    @contacts = @contacts.limit(per_page).offset(offset)
    
    render json: {
      data: @contacts.map { |contact| contact_json(contact) },
      pagination: {
        page: page,
        per_page: per_page,
        total_count: total_count,
        total_pages: (total_count.to_f / per_page).ceil
      }
    }
  end

  # GET /contacts/:id
  def show
    render json: contact_json(@contact)
  end

  # POST /contacts
  def create
    @contact = Contact.new(contact_params)
    
    if @contact.save
      render json: contact_json(@contact), status: :created
    else
      render json: { errors: @contact.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /contacts/:id
  def update
    if @contact.update(contact_params)
      render json: contact_json(@contact)
    else
      render json: { errors: @contact.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /contacts/:id
  def destroy
    @contact.destroy
    head :no_content
  end

  private

  def set_contact
    @contact = Contact.includes(:account, :owner).find(params[:id])
  end

  def contact_params
    params.require(:contact).permit(:first_name, :last_name, :email, :phone, :job_title, :notes, :account_id, :owner_id)
  end

  def contact_json(contact)
    {
      id: contact.id,
      first_name: contact.first_name,
      last_name: contact.last_name,
      email: contact.email,
      phone: contact.phone,
      job_title: contact.job_title,
      notes: contact.notes,
      account_id: contact.account_id,
      account: contact.account ? { id: contact.account.id, name: contact.account.name } : nil,
      owner_id: contact.owner_id,
      owner: contact.owner ? { id: contact.owner.id, name: contact.owner.name, email: contact.owner.email } : nil,
      created_at: contact.created_at,
      updated_at: contact.updated_at
    }
  end
end
