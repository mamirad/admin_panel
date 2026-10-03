class CategoriesController < ApplicationController
  before_action :set_category, only: %i[show edit update destroy]

  def index
    @categories = Category.order(:name)
  end

  def show
  end

  def new
    @category = Category.new
  end

  def edit
  end

  def create
    @category = Category.new(category_params)

    respond_to do |format|
      if @category.save
        format.html { redirect_to categories_path, notice: "Category was successfully created." }
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.append("categories_list", partial: "categories/category", locals: { category: @category }),
            turbo_stream.replace("category_form", partial: "categories/empty_form")
          ]
        end
      else
        format.html { render :new, status: :unprocessable_entity }
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("category_form", partial: "categories/form", locals: { category: @category }),
                 status: :unprocessable_entity
        end
      end
    end
  end

  def update
    respond_to do |format|
      if @category.update(category_params)
        format.html { redirect_to categories_path, notice: "Category was successfully updated." }
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace(@category, partial: "categories/category", locals: { category: @category }),
            turbo_stream.replace("category_form", partial: "categories/empty_form")
          ]
        end
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("category_form", partial: "categories/form", locals: { category: @category }),
                 status: :unprocessable_entity
        end
      end
    end
  end

  def destroy
    @category.destroy!

    respond_to do |format|
      format.html { redirect_to categories_path, notice: "Category was successfully deleted.", status: :see_other }
      format.turbo_stream { render turbo_stream: turbo_stream.remove(@category) }
    end
  end

  private

  def set_category
    @category = Category.find(params[:id])
  end

  def category_params
    params.expect(category: [:name, :description])
  end
end