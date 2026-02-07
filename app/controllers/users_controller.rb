# frozen_string_literal: true

class UsersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user, only: [:show, :update, :destroy, :upload_picture, :remove_picture]

  # GET /users
  def index
    @users = User.all.order(:name)
    render json: @users.map { |user| user_json(user) }
  end

  # GET /users/:id
  def show
    render json: user_json(@user)
  end

  # POST /users
  def create
    @user = User.new(user_params)
    
    if @user.save
      render json: user_json(@user), status: :created
    else
      render json: { errors: @user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /users/:id
  def update
    # Don't allow updating password through this endpoint (use password reset)
    update_params = user_params.except(:password, :password_confirmation)
    
    if @user.update(update_params)
      render json: user_json(@user)
    else
      render json: { errors: @user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /users/:id
  def destroy
    @user.destroy
    head :no_content
  end

  # POST /users/:id/upload_picture
  def upload_picture
    if params[:signed_id].present?
      blob = ActiveStorage::Blob.find_signed(params[:signed_id])
      @user.picture.attach(blob) if blob
      render json: user_json(@user)
    else
      render json: { errors: ['No signed_id provided'] }, status: :unprocessable_entity
    end
  end

  # DELETE /users/:id/remove_picture
  def remove_picture
    @user.picture.purge if @user.picture.attached?
    render json: user_json(@user)
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation, :job_title, :picture)
  end

  def user_json(user)
    {
      id: user.id,
      email: user.email,
      name: user.name,
      job_title: user.job_title,
      provider: user.provider,
      uid: user.uid,
      picture: user.picture.attached? ? {
        id: user.picture.id,
        filename: user.picture.filename.to_s,
        content_type: user.picture.content_type,
        byte_size: user.picture.byte_size,
        url: file_url(user.picture),
        thumbnail_url: image_variant_url(user.picture, :thumbnail),
        created_at: user.picture.created_at
      } : nil,
      created_at: user.created_at,
      updated_at: user.updated_at
    }
  end
end
