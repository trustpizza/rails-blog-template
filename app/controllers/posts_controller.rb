class PostsController < ApplicationController
  before_action :set_post, only: [:show, :edit, :update, :destroy, :publish, :unpublish, :toggle_live]
  before_action :require_author_or_above, only: [:new, :create, :edit, :update, :destroy, :drafts]
  before_action :require_publisher_or_above, only: [:publish, :unpublish, :toggle_live]
  before_action :check_post_ownership, only: [:edit, :update, :destroy]

  # GET /posts
  def index
    @posts = Post.published.includes(:author, :category, :tags)
    
    # Filter by category if specified
    if params[:category_id].present?
      @category = Category.find(params[:category_id])
      @posts = @posts.where(category: @category.subtree_ids)
    end
    
    # Filter by tag if specified  
    if params[:tag].present?
      @posts = @posts.with_tag(params[:tag])
      @current_tag = params[:tag]
    end
    
    # Search functionality
    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @posts = @posts.left_joins(:rich_text_content)
                     .where("posts.title ILIKE ? OR action_text_rich_texts.body ILIKE ?", 
                           search_term, search_term)
    end
    
    @posts = @posts.order(published_at: :desc).limit(20)
    
    # Load categories and tags for filter UI
    @categories = Category.root_categories.includes(:children)
    @popular_tags = Tag.joins(:taggings)
                      .where(taggings: { taggable_type: 'Post' })
                      .group('tags.id')
                      .order('COUNT(taggings.id) DESC')
                      .limit(20)
  end

  # GET /posts/drafts
  def drafts
    # Publishers and admins can see all drafts to review and publish
    # Authors can only see their own drafts
    if current_user.can_publish_posts?
      @posts = Post.drafts.includes(:author, :category, :tags)
    else
      @posts = current_user.posts.drafts.includes(:category, :tags)
    end
    
    @posts = @posts.order(updated_at: :desc).limit(20)
  end

  # GET /posts/1
  def show
    # Only show published posts to non-authors, or posts the user can edit
    unless @post.published? || can_edit_post?(@post)
      redirect_to root_path, alert: 'Post not found.'
      return
    end
    
    @related_posts = Post.published
                        .where.not(id: @post.id)
                        .where(category: @post.category)
                        .limit(3)
                        .order(published_at: :desc) if @post.category
  end

  # GET /posts/new
  def new
    @post = Post.new
    @categories = Category.all.order(:name)
  end

  # GET /posts/1/edit
  def edit
    @categories = Category.all.order(:name)
  end

  # POST /posts
  def create
    @post = current_user.posts.build(post_params)
    @post.author = current_user

    if @post.save
      redirect_to @post, notice: 'Post was successfully created.'
    else
      @categories = Category.all.order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /posts/1
  def update
    if @post.update(post_params)
      redirect_to @post, notice: 'Post was successfully updated.'
    else
      @categories = Category.all.order(:name)
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /posts/1
  def destroy
    @post.destroy
    redirect_to posts_url, notice: 'Post was successfully deleted.'
  end

  # PATCH /posts/1/publish
  def publish
    if @post.publish!
      respond_to do |format|
        format.html { redirect_to @post, notice: 'Post was successfully published.' }
        format.json { render json: { status: 'published', message: 'Post was successfully published.', post: { id: @post.id, title: @post.title, published: @post.published } } }
        format.turbo_stream { 
          render turbo_stream: [
            turbo_stream.update("post_#{@post.id}_status", partial: 'posts/status', locals: { post: @post }),
            turbo_stream.update("post_#{@post.id}_actions", partial: 'posts/show_action_buttons', locals: { post: @post, show_page: true })
          ]
        }
      end
    else
      respond_to do |format|
        format.html { redirect_to @post, alert: 'Failed to publish post.' }
        format.json { render json: { error: 'Failed to publish post.' }, status: :unprocessable_entity }
        format.turbo_stream { render turbo_stream: turbo_stream.replace("post_#{@post.id}_status", partial: 'posts/status_error', locals: { post: @post, error: 'Failed to publish post.' }) }
      end
    end
  end

  # PATCH /posts/1/unpublish
  def unpublish
    if @post.unpublish!
      respond_to do |format|
        format.html { redirect_to @post, notice: 'Post was successfully unpublished.' }
        format.json { render json: { status: 'unpublished', message: 'Post was successfully unpublished.', post: { id: @post.id, title: @post.title, published: @post.published } } }
        format.turbo_stream { 
          render turbo_stream: [
            turbo_stream.update("post_#{@post.id}_status", partial: 'posts/status', locals: { post: @post }),
            turbo_stream.update("post_#{@post.id}_actions", partial: 'posts/show_action_buttons', locals: { post: @post, show_page: true })
          ]
        }
      end
    else
      respond_to do |format|
        format.html { redirect_to @post, alert: 'Failed to unpublish post.' }
        format.json { render json: { error: 'Failed to unpublish post.' }, status: :unprocessable_entity }
        format.turbo_stream { render turbo_stream: turbo_stream.replace("post_#{@post.id}_status", partial: 'posts/status_error', locals: { post: @post, error: 'Failed to unpublish post.' }) }
      end
    end
  end

  # PATCH /posts/1/toggle_live
  def toggle_live
    if @post.published?
      @post.unpublish!
      redirect_to @post, notice: 'Post was unpublished.'
    else
      @post.publish!
      redirect_to @post, notice: 'Post was published.'
    end
  end

  private

  def set_post
    @post = Post.find(params[:id])
  end

  def check_post_ownership
    unless can_edit_post?(@post)
      redirect_to root_path, alert: 'You can only edit your own posts.'
    end
  end

  def post_params
    permitted_params = [:title, :content, :category_id, :featured, tag_names: []]
    
    # Only publishers and admins can set published status directly
    if can_publish_posts?
      permitted_params += [:published, :published_at]
    end
    
    params.require(:post).permit(permitted_params)
  end
end