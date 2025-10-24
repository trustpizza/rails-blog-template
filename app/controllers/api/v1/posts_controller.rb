class Api::V1::PostsController < Api::V1::BaseController
  before_action :set_post, only: [:show, :update, :destroy, :publish, :unpublish]
  before_action :check_author_permission, only: [:create, :update, :destroy]
  before_action :check_publisher_permission, only: [:publish, :unpublish]
  
  # GET /api/v1/posts
  def index
    @posts = Post.published.includes(:author, :category, :tags)
    
    # Filter by category if specified
    if params[:category_id].present?
      category = Category.find(params[:category_id])
      @posts = @posts.where(category_id: category.subtree_ids)
    end
    
    # Filter by tag if specified
    if params[:tag].present?
      @posts = @posts.with_tag(params[:tag])
    end
    
    # Search functionality
    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @posts = @posts.left_joins(:rich_text_content)
                     .where("posts.title ILIKE ? OR action_text_rich_texts.body ILIKE ?", 
                           search_term, search_term)
    end
    
    @posts = @posts.order(published_at: :desc).limit(20)
    
    render json: {
      posts: @posts.map { |post| post_json(post) },
      meta: {
        count: @posts.count,
        filters: {
          category_id: params[:category_id],
          tag: params[:tag],
          search: params[:search]
        }
      }
    }
  end
  
  # GET /api/v1/posts/drafts
  def drafts
    return forbidden_response unless current_user.author? || current_user.publisher? || current_user.admin?
    
    @posts = if current_user.admin? || current_user.publisher?
               Post.drafts.includes(:author, :category, :tags)
             else
               current_user.posts.drafts.includes(:category, :tags)
             end
    
    @posts = @posts.order(updated_at: :desc).limit(20)
    
    render json: {
      drafts: @posts.map { |post| post_json(post) },
      meta: {
        count: @posts.count
      }
    }
  end
  
  # GET /api/v1/posts/:id
  def show
    # Check if user can view this post
    unless @post.published? || can_edit_post?(@post)
      return forbidden_response
    end
    
    render json: { post: post_json(@post, include_content: true) }
  end
  
  # POST /api/v1/posts
  def create
    @post = current_user.posts.build(post_params)
    
    if @post.save
      render json: { 
        post: post_json(@post, include_content: true),
        message: 'Post created successfully'
      }, status: :created
    else
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Post could not be created',
          details: @post.errors.full_messages
        }
      }, status: :unprocessable_entity
    end
  end
  
  # PATCH/PUT /api/v1/posts/:id
  def update
    if @post.update(post_params)
      render json: { 
        post: post_json(@post, include_content: true),
        message: 'Post updated successfully'
      }
    else
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Post could not be updated',
          details: @post.errors.full_messages
        }
      }, status: :unprocessable_entity
    end
  end
  
  # DELETE /api/v1/posts/:id
  def destroy
    @post.destroy
    render json: { message: 'Post deleted successfully' }
  end
  
  # POST /api/v1/posts/:id/publish
  def publish
    @post.publish!
    render json: { 
      post: post_json(@post),
      message: 'Post published successfully'
    }
  end
  
  # POST /api/v1/posts/:id/unpublish
  def unpublish
    @post.unpublish!
    render json: { 
      post: post_json(@post),
      message: 'Post unpublished successfully'
    }
  end
  
  private
  
  def set_post
    @post = Post.find(params[:id])
  end
  
  def post_params
    permitted = [:title, :category_id, tag_names: []]
    
    # Only publishers and admins can set publishing fields
    if current_user.publisher? || current_user.admin?
      permitted += [:published, :featured, :published_at]
    end
    
    # Include content parameter
    permitted << :content
    
    params.require(:post).permit(permitted)
  end
  
  def post_json(post, include_content: false)
    data = {
      id: post.id,
      title: post.title,
      slug: post.slug,
      published: post.published?,
      featured: post.featured?,
      published_at: post.published_at,
      created_at: post.created_at,
      updated_at: post.updated_at,
      author: {
        id: post.author.id,
        email: post.author.email,
        role: post.author.role
      },
      category: post.category ? {
        id: post.category.id,
        name: post.category.name,
        slug: post.category.slug,
        breadcrumbs: post.category.breadcrumbs
      } : nil,
      tags: post.tags.map { |tag| 
        {
          id: tag.id,
          name: tag.name
        }
      }
    }
    
    if include_content
      data[:content] = post.content.to_s
    end
    
    data
  end
  
  def check_author_permission
    return forbidden_response unless current_user.author? || current_user.publisher? || current_user.admin?
  end
  
  def check_publisher_permission
    return forbidden_response unless current_user.publisher? || current_user.admin?
  end
  
  def can_edit_post?(post)
    return true if current_user.admin? || current_user.publisher?
    return true if current_user.author? && post.author == current_user
    false
  end
  
  def forbidden_response
    render json: {
      error: {
        type: 'Forbidden',
        message: 'You do not have permission to perform this action'
      }
    }, status: :forbidden
  end
end