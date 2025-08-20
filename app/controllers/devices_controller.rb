require 'selenium-webdriver'
class DevicesController < ApplicationController
  before_action :set_device, only: %i[ show edit update destroy scan_qr ]

  def scan_qr
    unless @device.device_linked?
      @device.update(status: 'device_pending', qr_code: nil)
      @device.new_setup
    end
  end

  # GET /devices or /devices.json
  def index
    @devices = Device.all
  end

  # GET /devices/1 or /devices/1.json
  def show
  end

  # GET /devices/new
  def new
    @device = Device.new
  end

  # GET /devices/1/edit
  def edit
  end

  # POST /devices or /devices.json
  def create
    @device = Device.new(device_params)

    respond_to do |format|
      if @device.save
        format.html { redirect_to scan_qr_device_path(@device), notice: "Device was successfully created." }
        format.json { render :show, status: :created, location: @device }
        format.js
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @device.errors, status: :unprocessable_entity }
        format.js
      end
    end
  end

  # PATCH/PUT /devices/1 or /devices/1.json
  def update
    respond_to do |format|
      if @device.update(device_params)
        format.html { redirect_to @device, notice: "Device was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @device }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @device.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /devices/1 or /devices/1.json
  def destroy
    # profile = "profile #{@device.id}"
    @device.destroy!
    # folder_path = Rails.root.join('~/.config/wa-google-chrome',profile)
    # FileUtils.rm_rf(folder_path)

    respond_to do |format|
      format.html { redirect_to devices_path, notice: "Device was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_device
      @device = Device.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def device_params
      params.expect(device: [ :name, :status, :webhook_url ])
    end
end
