class TagsController < ApplicationController
  before_action :set_tag, only: [:show, :edit, :update, :destroy]
  before_action :require_admin, only: [:new, :create, :edit, :update, :destroy]

  # GET /tags
  def index
    @tags = Tag.joins(:taggings)
               .group('tags.id')
               .order('COUNT(taggings.id) DESC, tags.name ASC')
    
    # Search functionality
    if params[:search].present?
      @tags = @tags.where('tags.name ILIKE ?', "%#{params[:search]}%")
    end
    
    # Filter by taggable type
    if params[:taggable_type].present?
      @tags = @tags.where(taggings: { taggable_type: params[:taggable_type] })
    end
    
    @tags = @tags.limit(50) # Limit for performance
    @search_term = params[:search]
  end

  # GET /tags/1
  def show
    @posts = Post.joins(:taggings)
                 .where(taggings: { tag: @tag })
                 .published
                 .includes(:author, :category, :tags)
                 .order(published_at: :desc)
                 .limit(20)
    
    @usage_count = @tag.taggings.count
    @posts_count = @tag.taggings.where(taggable_type: 'Post').count
  end

  # GET /tags/new
  def new
    @tag = Tag.new
  end

  # GET /tags/1/edit
  def edit
  end

  # POST /tags
  def create
    @tag = Tag.new(tag_params)

    if @tag.save
      redirect_to @tag, notice: 'Tag was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /tags/1
  def update
    if @tag.update(tag_params)
      redirect_to @tag, notice: 'Tag was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /tags/1
  def destroy
    if @tag.taggings.any?
      redirect_to @tag, alert: 'Cannot delete tag that is in use. Remove from all tagged items first.'
    else
      @tag.destroy
      redirect_to tags_url, notice: 'Tag was successfully deleted.'
    end
  end

  # GET /tags/popular
  def popular
    @tags = Tag.joins(:taggings)
               .where(taggings: { taggable_type: 'Post' })
               .group('tags.id')
               .order('COUNT(taggings.id) DESC')
               .limit(20)
    
    render :index
  end

  private

  def set_tag
    @tag = Tag.find(params[:id])
  end

  def tag_params
    params.require(:tag).permit(:name)
  end
end