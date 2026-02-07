# frozen_string_literal: true

class CommentsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_comment, only: [:show, :update, :destroy]

  # GET /comments?commentable_type=Lead&commentable_id=1
  def index
    commentable_type = params[:commentable_type]
    commentable_id = params[:commentable_id]
    
    if commentable_type.present? && commentable_id.present?
      commentable_class = commentable_type.constantize
      commentable = commentable_class.find(commentable_id)
      @comments = commentable.comments.top_level.includes(:user, :tagged_users, :replies).order(created_at: :desc)
    else
      @comments = Comment.all.includes(:user, :tagged_users).order(created_at: :desc)
    end
    
    render json: @comments.map { |comment| comment_json(comment) }
  end

  # GET /comments/:id
  def show
    render json: comment_json(@comment)
  end

  # POST /comments
  def create
    @comment = Comment.new(comment_params)
    @comment.user = current_user
    
    if @comment.save
      # Handle tagged users
      tagged_user_ids = params[:comment][:tagged_user_ids] if params[:comment][:tagged_user_ids].present?
      if tagged_user_ids.present?
        tagged_user_ids.each do |user_id|
          @comment.comment_user_tags.create(user_id: user_id)
        end
      end
      
      render json: comment_json(@comment.reload), status: :created
    else
      render json: { errors: @comment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /comments/:id
  def update
    if @comment.update(comment_params)
      # Update tagged users
      tagged_user_ids = params[:comment][:tagged_user_ids] if params[:comment][:tagged_user_ids].present?
      if tagged_user_ids.present?
        @comment.comment_user_tags.destroy_all
        tagged_user_ids.each do |user_id|
          @comment.comment_user_tags.create(user_id: user_id)
        end
      end
      
      render json: comment_json(@comment.reload)
    else
      render json: { errors: @comment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /comments/:id
  def destroy
    @comment.destroy
    head :no_content
  end

  private

  def set_comment
    @comment = Comment.find(params[:id])
  end

  def comment_params
    params.require(:comment).permit(:body, :commentable_type, :commentable_id, :parent_comment_id)
  end

  def comment_json(comment)
    {
      id: comment.id,
      body: comment.body,
      user: {
        id: comment.user.id,
        name: comment.user.name,
        email: comment.user.email
      },
      commentable_type: comment.commentable_type,
      commentable_id: comment.commentable_id,
      parent_comment_id: comment.parent_comment_id,
      tagged_users: comment.tagged_users.map { |user| { id: user.id, name: user.name, email: user.email } },
      replies: comment.replies.order(created_at: :asc).map { |reply| comment_json(reply) },
      created_at: comment.created_at,
      updated_at: comment.updated_at
    }
  end
end
