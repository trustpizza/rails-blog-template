class Api::V1::TagsController < Api::V1::BaseController
  skip_before_action :authenticate_api_user!, only: [:index, :show, :posts, :popular, :search]
  before_action :set_tag, only: [:show, :update, :destroy, :posts]
  before_action :check_admin_permission, only: [:create, :update, :destroy, :bulk_create]
  
  # GET /api/v1/tags
  def index
    @tags = Tag.joins(:taggings)
               .group('tags.id')
               .order('COUNT(taggings.id) DESC, tags.name ASC')
    
    # Optional filtering
    if params[:search].present?
      @tags = @tags.where('tags.name ILIKE ?', "%#{params[:search]}%")
    end
    
    if params[:taggable_type].present?
      @tags = @tags.where(taggings: { taggable_type: params[:taggable_type] })
    end
    
    # Get total count before pagination
    total_count = @tags.count.values.sum  # Handle grouped count result
    
    # Pagination
    page = params[:page]&.to_i || 1
    per_page = [params[:per_page]&.to_i || 20, 100].min
    offset = (page - 1) * per_page
    
    @tags = @tags.limit(per_page).offset(offset)
    
    render json: {
      tags: @tags.map { |tag| tag_json(tag) },
      meta: {
        current_page: page,
        per_page: per_page,
        total_count: total_count,
        total_pages: (total_count.to_f / per_page).ceil
      }
    }
  end
  
  # GET /api/v1/tags/:id
  def show
    render json: {
      tag: tag_json(@tag, include_posts: true)
    }
  end
  
  # POST /api/v1/tags
  def create
    @tag = Tag.new(tag_params)
    
    if @tag.save
      render json: {
        tag: tag_json(@tag),
        message: 'Tag created successfully'
      }, status: :created
    else
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Tag could not be created',
          details: @tag.errors.full_messages
        }
      }, status: :unprocessable_entity
    end
  end
  
  # PATCH/PUT /api/v1/tags/:id
  def update
    if @tag.update(tag_params)
      render json: {
        tag: tag_json(@tag),
        message: 'Tag updated successfully'
      }
    else
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Tag could not be updated',
          details: @tag.errors.full_messages
        }
      }, status: :unprocessable_entity
    end
  end
  
  # DELETE /api/v1/tags/:id
  def destroy
    if @tag.taggings.any?
      render json: {
        error: {
          type: 'ValidationError',
          message: 'Cannot delete tag that is in use. Remove from all tagged items first.',
          usage_count: @tag.taggings.count
        }
      }, status: :unprocessable_entity
    else
      @tag.destroy
      render json: { message: 'Tag deleted successfully' }
    end
  end
  
  # GET /api/v1/tags/:id/posts
  def posts
    set_tag
    @posts = Post.joins(:taggings)
                 .where(taggings: { tag: @tag })
                 .published
                 .includes(:author, :category, :tags)
                 .order(published_at: :desc)
                 .limit(20)
    
    render json: {
      posts: @posts.map { |post| post_summary_json(post) },
      tag: {
        id: @tag.id,
        name: @tag.name
      },
      meta: {
        count: @posts.count
      }
    }
  end
  
  # GET /api/v1/tags/popular
  def popular
    @tags = Tag.joins(:taggings)
               .where(taggings: { taggable_type: 'Post' })
               .group('tags.id')
               .order('COUNT(taggings.id) DESC')
               .limit(params[:limit]&.to_i || 10)
    
    render json: {
      tags: @tags.map { |tag| 
        tag_json(tag).merge(
          posts_count: tag.taggings.where(taggable_type: 'Post').count
        )
      }
    }
  end
  
  # POST /api/v1/tags/bulk_create
  def bulk_create
    tag_names = params[:tag_names] || []
    
    if tag_names.empty?
      render json: {
        error: {
          type: 'ValidationError',
          message: 'No tag names provided'
        }
      }, status: :unprocessable_entity
      return
    end
    
    created_tags = []
    existing_tags = []
    errors = []
    
    tag_names.each do |name|
      name = name.strip
      next if name.blank?
      
      existing_tag = Tag.find_by(name: name)
      if existing_tag
        existing_tags << existing_tag
      else
        tag = Tag.new(name: name)
        if tag.save
          created_tags << tag
        else
          errors << { name: name, errors: tag.errors.full_messages }
        end
      end
    end
    
    render json: {
      created: created_tags.map { |tag| tag_json(tag) },
      existing: existing_tags.map { |tag| tag_json(tag) },
      errors: errors,
      message: "Created #{created_tags.count} tags, found #{existing_tags.count} existing"
    }, status: created_tags.any? ? :created : :ok
  end
  
  # GET /api/v1/tags/search
  def search
    query = params[:q]&.strip
    
    if query.blank?
      render json: { tags: [] }
      return
    end
    
    @tags = Tag.where('name ILIKE ?', "%#{query}%")
               .order(:name)
               .limit(10)
    
    render json: {
      tags: @tags.map { |tag| tag_json(tag, minimal: true) },
      query: query
    }
  end
  
  private
  
  def set_tag
    @tag = Tag.find(params[:id])
  end
  
  def tag_params
    params.require(:tag).permit(:name)
  end
  
  def tag_json(tag, include_posts: false, minimal: false)
    data = {
      id: tag.id,
      name: tag.name
    }
    
    unless minimal
      data.merge!({
        usage_count: tag.taggings.count,
        posts_count: tag.taggings.where(taggable_type: 'Post').count,
        created_at: tag.created_at,
        updated_at: tag.updated_at
      })
    end
    
    if include_posts
      posts = Post.joins(:taggings)
                  .where(taggings: { tag: tag })
                  .published
                  .limit(5)
      data[:posts] = posts.map { |post| post_summary_json(post) }
    end
    
    data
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
      },
      category: {
        id: post.category.id,
        name: post.category.name
      }
    }
  end
  
  def check_admin_permission
    render json: {
      error: {
        type: 'Forbidden',
        message: 'Only administrators can manage tags'
      }
    }, status: :forbidden unless current_user&.has_role?(:admin)
  end
end