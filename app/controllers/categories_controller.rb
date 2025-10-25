class CategoriesController < ApplicationController
  before_action :set_category, only: [:show, :edit, :update, :destroy]
  before_action :require_admin, only: [:new, :create, :edit, :update, :destroy]

  # GET /categories
  def index
    @categories = Category.includes(:parent, :children, :posts).order(:name)
    @root_categories = Category.root_categories.includes(:children)
  end

  # GET /categories/1
  def show
    @posts = @category.posts.published.includes(:author, :tags)
                     .order(published_at: :desc)
                     .limit(20)
    
    @breadcrumbs = @category.breadcrumbs
    @child_categories = @category.children.includes(:posts)
  end

  # GET /categories/new
  def new
    @category = Category.new
    @categories = Category.all.order(:name)
  end

  # GET /categories/1/edit
  def edit
    @categories = Category.where.not(id: @category.subtree_ids).order(:name)
  end

  # POST /categories
  def create
    @category = Category.new(category_params)

    if @category.save
      redirect_to @category, notice: 'Category was successfully created.'
    else
      @categories = Category.all.order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /categories/1
  def update
    if @category.update(category_params)
      redirect_to @category, notice: 'Category was successfully updated.'
    else
      @categories = Category.where.not(id: @category.subtree_ids).order(:name)
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /categories/1
  def destroy
    if @category.posts.any?
      redirect_to @category, alert: 'Cannot delete category with posts. Move posts to another category first.'
    else
      @category.destroy
      redirect_to categories_url, notice: 'Category was successfully deleted.'
    end
  end

  private

  def set_category
    @category = Category.find(params[:id])
  end

  def category_params
    params.require(:category).permit(:name, :parent_id)
  end
end