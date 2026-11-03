# frozen_string_literal: true

require "prawn"

module Reports
  class DailySalesPdf
    PAGE_MARGIN = 32
    TABLE_HEADER_HEIGHT = 24
    ROW_HEIGHT = 22
    SECTION_GAP = 12
    PAGE_CONTENT_WIDTH = 728
    TOTAL_COLOR = "E9ECEF"

    def initialize(date:, report: DailySalesReport.new)
      @date = date.to_date
      @report = report
    end

    def render
      Prawn::Document.new(page_size: "LETTER", page_layout: :landscape, margin: PAGE_MARGIN) do |pdf|
        pdf.font "Helvetica"
        draw_title(pdf)
        draw_table(
          pdf,
          "Sold Products Detail",
          ["Customer", "Product Name", "Qty", "Total Amount", "Paid By"],
          sold_item_rows,
          [145, 210, 70, 145, 158]
        )
        draw_table(
          pdf,
          "Sale Summary by Product",
          ["Product", "Qty", "Total"],
          product_summary_rows,
          [390, 120, 218]
        )
        draw_table(
          pdf,
          "Credit (Udhaar) Sales",
          ["Customer", "Product", "Rate", "Qty", "Total"],
          credit_sale_rows,
          [150, 210, 130, 90, 148]
        )
        draw_summary(pdf, @report.summary(@date))
        pdf.number_pages(
          "Page <page> of <total>",
          at: [pdf.bounds.right - 100, 0],
          width: 100,
          align: :right,
          size: 8
        )
      end.render
    end

    private

    def draw_title(pdf)
      shop_name = PosSettings.fetch("shop_name", "").presence || "Shop"
      pdf.text safe_text(shop_name), size: 16, style: :bold, align: :center
      pdf.move_down 3
      pdf.text "Daily Sales Report", size: 14, style: :bold, align: :center
      pdf.move_down 4
      pdf.text "Report Date: #{@date.strftime('%d %b %Y')}    Generated: #{Time.current.strftime('%d %b %Y %H:%M')}",
               size: 8, color: "666666", align: :center
      pdf.move_down 14
    end

    def sold_item_rows
      rows = @report.sold_items(@date)
      rows = [{ customer: "No sales", product_name: nil, quantity: nil, total_amount: nil, paid_by: nil }, *rows] if rows.length == 1
      rows.map do |row|
        [row[:customer] == "TOTAL" ? "TOTAL" : row[:customer], row[:product_name], quantity(row[:quantity]),
         row[:total_amount] && money(row[:total_amount]), row[:paid_by]]
      end
    end

    def product_summary_rows
      rows = @report.product_summary(@date)
      rows = [{ product: "No sales", quantity: nil, total: nil }, *rows] if rows.length == 1
      rows.map { |row| [row[:product], quantity(row[:quantity]), row[:total] && money(row[:total])] }
    end

    def credit_sale_rows
      rows = @report.credit_sales(@date)
      rows = [{ customer: "No sales", product: nil, rate: nil, quantity: nil, total: nil }, *rows] if rows.length == 1
      rows.map do |row|
        [row[:customer], row[:product], row[:rate] && money(row[:rate]), quantity(row[:quantity]),
         row[:total] && money(row[:total])]
      end
    end

    def draw_table(pdf, title, headers, rows, widths)
      raise ArgumentError, "Table columns must fit the page" unless widths.sum == PAGE_CONTENT_WIDTH

      ensure_space(pdf, 44 + TABLE_HEADER_HEIGHT + ROW_HEIGHT)
      pdf.text title, size: 11, style: :bold
      pdf.move_down 5
      draw_table_header(pdf, headers, widths)

      rows.each do |row|
        if pdf.cursor < pdf.bounds.bottom + ROW_HEIGHT
          pdf.start_new_page
          draw_table_header(pdf, headers, widths)
        end
        draw_table_row(pdf, row, widths, total_row: row.first == "TOTAL")
      end
      pdf.move_down SECTION_GAP
    end

    def draw_table_header(pdf, headers, widths)
      y = pdf.cursor
      pdf.fill_color "E9ECEF"
      pdf.fill_rectangle([0, y], widths.sum, TABLE_HEADER_HEIGHT)
      pdf.fill_color "000000"
      draw_cells(pdf, headers, y, widths, height: TABLE_HEADER_HEIGHT, bold: true)
      pdf.move_down TABLE_HEADER_HEIGHT
    end

    def draw_table_row(pdf, values, widths, total_row: false)
      y = pdf.cursor
      if total_row
        pdf.stroke_color "000000"
        pdf.stroke_line([0, y], [widths.sum, y])
      end
      pdf.fill_color TOTAL_COLOR if total_row
      pdf.fill_rectangle([0, y], widths.sum, ROW_HEIGHT) if total_row
      pdf.fill_color "000000"
      draw_cells(pdf, values, y, widths, height: ROW_HEIGHT, bold: total_row)
      pdf.stroke_color "DDE1E5"
      pdf.stroke_line([0, y - ROW_HEIGHT], [widths.sum, y - ROW_HEIGHT])
      pdf.stroke_color "000000"
      pdf.move_down ROW_HEIGHT
    end

    def draw_cells(pdf, values, y, widths, height:, bold: false)
      x = 0
      values.zip(widths).each_with_index do |(value, width), index|
        pdf.text_box(
          safe_text(value),
          at: [x + 4, y - 3],
          width: width - 8,
          height: height - 6,
          size: bold ? 8 : 7.5,
          style: bold ? :bold : :normal,
          overflow: :shrink_to_fit,
          valign: :center,
          align: numeric_column?(index, values.length) ? :right : :left
        )
        x += width
      end
    end

    def draw_summary(pdf, summary)
      ensure_space(pdf, 190)
      pdf.text "Summary", size: 11, style: :bold
      pdf.move_down 5
      rows = [
        ["Opening Balance (cash, end of previous day)", summary[:opening_balance]],
        ["Total Sale Amount (opening + sales)", summary[:total_sale_amount]],
        ["Less: Credit (Udhaar)", summary[:credit_total]],
        ["Closing Balance", summary[:closing_balance]],
        ["Net Collected Sales (closing - opening)", summary[:net_collected_sales]],
        ["Cash in Shop (drawer)", summary[:cash_in_shop]],
        ["Amount That Should Exist in Shop at Day End", summary[:expected_at_day_end]],
        ["Cash-Only Collected", summary[:cash_only_collected]],
        ["Expected Cash in Drawer", summary[:expected_cash_in_drawer]]
      ]
      widths = [540, 188]
      rows.each_with_index do |(label, amount), index|
        if pdf.cursor < pdf.bounds.bottom + ROW_HEIGHT
          pdf.start_new_page
        end
        draw_table_row(pdf, [label, money(amount)], widths, total_row: index == 6)
      end
    end

    def ensure_space(pdf, height)
      pdf.start_new_page if pdf.cursor < pdf.bounds.bottom + height
    end

    def numeric_column?(index, length)
      index.positive? && (index == length - 1 || index == length - 2 || length == 3 && index == 1)
    end

    def quantity(value)
      return if value.nil?

      value.to_d.to_s("F")
    end

    def money(value)
      number_with_delimiter(value.to_d, delimiter: ",", separator: ".", precision: 2)
    end

    def number_with_delimiter(number, **options)
      ActionController::Base.helpers.number_with_delimiter(number, **options)
    end

    def safe_text(value)
      value.to_s.encode("Windows-1252", invalid: :replace, undef: :replace, replace: "?").encode("UTF-8")
    end
  end
end
