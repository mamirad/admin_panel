require "prawn"

module Reports
  class SalesPdf
    COLUMN_WIDTHS = [68, 78, 110, 65, 65, 65, 65, 65, 65, 60].freeze
    HEADERS = %w[Invoice Date Customer Subtotal Discount Tax Total Paid Balance Status].freeze
    ROW_HEIGHT = 20
    HEADER_HEIGHT = 24

    def initialize(sales:)
      @sales = sales
    end

    def render
      Prawn::Document.new(page_size: "LETTER", page_layout: :landscape, margin: 32) do |pdf|
        draw_title(pdf)
        draw_table_header(pdf)

        @sales.each do |sale|
          if pdf.cursor < pdf.bounds.bottom + ROW_HEIGHT
            pdf.start_new_page
            draw_table_header(pdf)
          end
          draw_sale_row(pdf, sale)
        end
      end.render
    end

    private

    def draw_title(pdf)
      pdf.text "Sales History", size: 16, style: :bold
      pdf.move_down 4
      pdf.text "Generated #{Time.current.strftime('%d %b %Y %H:%M')}", size: 8, color: "666666"
      pdf.move_down 12
    end

    def draw_table_header(pdf)
      y = pdf.cursor
      pdf.fill_color "E9ECEF"
      pdf.fill_rectangle([0, y], COLUMN_WIDTHS.sum, HEADER_HEIGHT)
      pdf.fill_color "000000"

      draw_cells(pdf, HEADERS, y, bold: true)
      pdf.move_down HEADER_HEIGHT
    end

    def draw_sale_row(pdf, sale)
      y = pdf.cursor
      values = [
        sale.invoice_no,
        sale.sold_at&.strftime("%d %b %Y"),
        sale.business_partner&.name || "Walk-in",
        money(sale.subtotal),
        money(sale.discount),
        money(sale.tax),
        money(sale.total),
        money(sale.paid_amount),
        money(sale.balance_due),
        sale.status.humanize
      ]

      draw_cells(pdf, values, y)
      pdf.stroke_color "DDE1E5"
      pdf.stroke_line([0, y - ROW_HEIGHT], [COLUMN_WIDTHS.sum, y - ROW_HEIGHT])
      pdf.stroke_color "000000"
      pdf.move_down ROW_HEIGHT
    end

    def draw_cells(pdf, values, y, bold: false)
      x = 0
      values.zip(COLUMN_WIDTHS).each do |value, width|
        pdf.text_box(
          safe_text(value),
          at: [x + 3, y - 3],
          width: width - 6,
          height: (bold ? HEADER_HEIGHT : ROW_HEIGHT) - 6,
          size: bold ? 7 : 6.5,
          style: bold ? :bold : :normal,
          overflow: :shrink_to_fit,
          valign: :center
        )
        x += width
      end
    end

    def money(amount)
      format("PKR %.2f", amount.to_d)
    end

    def safe_text(value)
      value.to_s.encode("Windows-1252", invalid: :replace, undef: :replace, replace: "?").encode("UTF-8")
    end
  end
end
