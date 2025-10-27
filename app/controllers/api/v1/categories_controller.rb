class Api::V1::CategoriesController < Api::V1::BaseController
  skip_before_action :authenticate_api_user!, only: [:index, :show, :tree, :posts]
  before_action :set_category, only: [:show, :update, :destroy, :posts]
  before_action :check_admin_permission, only: [:create, :update, :destroy]
  
  # GET /api/v1/categories
  def index
    @categories = Category.includes(:parent, :children, :posts).order(:name)
    
    render json: {
      categories: @categories.map { |category| category_json(category) }
    }
  end
  
  # GET /api/v1/categories/tree
  def tree
    @root_categories = Category.root_categories.includes(:children)
    
    render json: {
      categories: @root_categories.map { |category| category_tree_json(category) }
    }
  end
  
  # GET /api/v1/categories/:id
  def show
    render json: {
      category: category_json(@category, include_posts: true)
    }
  end
  
  # POST /api/v1/categories
  def create
    @category = Category.new(category_params)
    
    if @category.save
      render json: {
        category: category_json(@category),
        message: 'Category created successfully'
      }, status: :created
    else
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Category could not be created',
          details: @category.errors.full_messages
        }
      }, status: :unprocessable_entity
    end
  end
  
  # PATCH/PUT /api/v1/categories/:id
  def update
    if @category.update(category_params)
      render json: {
        category: category_json(@category),
        message: 'Category updated successfully'
      }
    else
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Category could not be updated',
          details: @category.errors.full_messages
        }
      }, status: :unprocessable_entity
    end
  end
  
  # DELETE /api/v1/categories/:id
  def destroy
    if @category.posts.any?
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Cannot delete category with posts. Move posts to another category first.',
          posts_count: @category.posts.count
        }
      }, status: :unprocessable_entity
    else
      @category.destroy
      render json: { message: 'Category deleted successfully' }
    end
  end
  
  # GET /api/v1/categories/:id/posts
  def posts
    set_category
    @posts = @category.posts.published.includes(:author, :tags)
                     .order(published_at: :desc)
                     .limit(20)
    
    render json: {
      posts: @posts.map { |post| post_summary_json(post) },
      category: {
        id: @category.id,
        name: @category.name,
        breadcrumbs: @category.breadcrumbs
      },
      meta: {
        count: @posts.count
      }
    }
  end
  
  private
  
  def set_category
    @category = Category.find(params[:id])
  end
  
  def category_params
    params.require(:category).permit(:name, :parent_id)
  end
  
  def category_json(category, include_posts: false)
    data = {
      id: category.id,
      name: category.name,
      slug: category.slug,
      parent_id: category.parent_id,
      breadcrumbs: category.breadcrumbs,
      depth: category.depth,
      is_leaf: category.leaf?,
      children_count: category.children.count,
      posts_count: category.posts.count,
      created_at: category.created_at,
      updated_at: category.updated_at
    }
    
    if include_posts
      data[:posts] = category.posts.published.limit(5).map { |post| post_summary_json(post) }
    end
    
    data
  end
  
  def category_tree_json(category)
    {
      id: category.id,
      name: category.name,
      slug: category.slug,
      posts_count: category.posts.count,
      children: category.children.map { |child| category_tree_json(child) }
    }
  end
  
  def post_summary_json(post)
    {
      id: post.id,
      title: post.title,
      slug: post.slug,
      published_at: post.published_at,
      author: {
        id: post.author.id,
        email: post.author.email
      }
    }
  end
  
  def check_admin_permission
    render json: {
      error: {
        type: 'Forbidden',
        message: 'Only administrators can manage categories'
      }
    }, status: :forbidden unless current_user&.has_role?(:admin)
  end
end