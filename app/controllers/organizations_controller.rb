class OrganizationsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_organization, only: [:show, :edit, :update, :destroy]
  before_action :authorize_organization_access!, only: [:edit, :update, :destroy]
  
  # GET /organizations
  # GET /organizations.json
  def index
    if current_user.superadmin?
      @organizations = Organization.all
    else
      @organizations = [current_user.organization]
    end
    
    respond_to do |format|
      format.html
      format.json { render json: @organizations }
    end
  end

  # GET /organizations/1
  # GET /organizations/1.json
  def show
    authorize_organization_view!
    
    respond_to do |format|
      format.html
      format.json { render json: @organization }
    end
  end

  # GET /organizations/new
  def new
    authorize_superadmin!
    @organization = Organization.new
    
    respond_to do |format|
      format.html
      format.json { render json: @organization }
    end
  end

  # GET /organizations/1/edit
  def edit
    respond_to do |format|
      format.html
      format.json { render json: @organization }
    end
  end

  # POST /organizations
  # POST /organizations.json
  def create
    authorize_superadmin!
    @organization = Organization.new(organization_params)

    respond_to do |format|
      if @organization.save
        format.html { redirect_to @organization, notice: 'Organization was successfully created.' }
        format.json { render json: @organization, status: :created }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @organization.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /organizations/1
  # PATCH/PUT /organizations/1.json
  def update
    respond_to do |format|
      if @organization.update(organization_params)
        format.html { redirect_to @organization, notice: 'Organization was successfully updated.' }
        format.json { render json: @organization }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @organization.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /organizations/1
  # DELETE /organizations/1.json
  def destroy
    respond_to do |format|
      if @organization.destroy
        format.html { redirect_to organizations_url, notice: 'Organization was successfully deleted.' }
        format.json { head :no_content }
      else
        format.html { redirect_to @organization, alert: 'Cannot delete organization with users.' }
        format.json { render json: { error: 'Cannot delete organization with users' }, status: :unprocessable_entity }
      end
    end
  end

  private

  def set_organization
    @organization = Organization.find(params[:id])
  end

  def organization_params
    params.require(:organization).permit(:name, :description, :logo)
  end

  # Authorization methods
  def authorize_superadmin!
    unless current_user.superadmin?
      respond_to do |format|
        format.html { redirect_to root_path, alert: 'Access denied. Superadmin required.' }
        format.json { render json: { error: 'Access denied' }, status: :forbidden }
      end
    end
  end

  def authorize_organization_access!
    unless current_user.can_manage_organization?(@organization)
      respond_to do |format|
        format.html { redirect_to root_path, alert: 'Access denied.' }
        format.json { render json: { error: 'Access denied' }, status: :forbidden }
      end
    end
  end

  def authorize_organization_view!
    unless current_user.superadmin? || current_user.organization == @organization
      respond_to do |format|
        format.html { redirect_to root_path, alert: 'Access denied.' }
        format.json { render json: { error: 'Access denied' }, status: :forbidden }
      end
    end
  end
end
