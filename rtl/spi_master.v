`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// SPI Master Controller
// 8-bit, MSB-first, SPI Mode 0, full duplex
// Default: 25 MHz system clock / 500 kHz SCLK
//////////////////////////////////////////////////////////////////////////////////
module spi_master #(parameter CLKS_PER_HALF = 25) (

    // SYSTEM SIGNALS
    input wire clk,
    input wire rst,

    // TRANSACTION CONTROL
    input wire start,
    input wire [7:0] tx_data,

    // SPI INPUT
    input wire miso,

    // SPI OUTPUTS
    output reg sclk,
    output reg cs_n,
    output wire mosi,

    // TRANSACTION STATUS
    output reg [7:0] rx_data,
    output reg busy,
    output reg done
);

    // CLOCK DIVIDER
    reg [4:0] clock_divider;

    always @(posedge clk) begin
        if (rst) begin
            clock_divider <= 0;
            sclk <= 0;
        end
        else if (!divider_enable) begin
            sclk <= 0;
            clock_divider <= 0;
        end
        else if (half_tick) begin
            sclk <= ~sclk;
            clock_divider <= 0;
        end
        else begin
            clock_divider <= clock_divider + 1'b1;
        end
    end

    // TX SHIFT REGISTER
    reg [7:0] tx_shift_reg;

    always @(posedge clk) begin
        if (rst) begin
            tx_shift_reg <= 0;
        end
        else if (load_tx) begin
            tx_shift_reg <= tx_data;
        end
        else if (shift_tick) begin
            tx_shift_reg <= {tx_shift_reg[6:0], 1'b0};
        end
    end

    assign mosi = tx_shift_reg[7];

    // RX SHIFT REGISTER
    reg [7:0] rx_shift_reg;

    always @(posedge clk) begin
        if (rst) begin
            rx_shift_reg <= 0;
        end
        else if (sample_tick) begin
            rx_shift_reg <= {rx_shift_reg[6:0], miso};
        end
    end

    // BIT COUNTER
    reg [3:0] bit_counter;

    always @(posedge clk) begin
        if (rst) begin
            bit_counter <= 0;
        end
        else if (clear_count) begin
            bit_counter <= 0;
        end
        else if (sample_tick && bit_counter < 4'd8) begin
            bit_counter <= bit_counter + 1'b1;
        end
    end

    // FSM
    reg [1:0] state;
    reg [1:0] next_state;

    localparam IDLE     = 2'b00,
               SETUP    = 2'b01,
               TRANSFER = 2'b10,
               FINISH   = 2'b11;

    always @(posedge clk) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    always @(*) begin
        // DEFAULT CASE
        next_state = state;

        case (state)

            // STATE 1: IDLE
            IDLE: begin
                if (start)
                    next_state = SETUP;
                else
                    next_state = IDLE;
            end

            // STATE 2: SETUP
            SETUP: begin
                next_state = TRANSFER;
            end

            // STATE 3: TRANSFER
            TRANSFER: begin
                if (bit_counter == 4'd8 && sclk == 1'b0)
                    next_state = FINISH;
                else
                    next_state = TRANSFER;
            end

            // STATE 4: FINISH
            FINISH: begin
                next_state = IDLE;
            end

            default: next_state = IDLE;

        endcase
    end

    // CONTROL SIGNAL DECLARATIONS
    wire divider_enable;
    wire half_tick;

    wire load_tx;
    wire clear_count;
    wire sample_tick;
    wire shift_tick;

    assign divider_enable = (state == TRANSFER);

    assign half_tick = divider_enable &&
                       (clock_divider == CLKS_PER_HALF - 1);

    assign load_tx = (state == SETUP);
    assign clear_count = (state == SETUP);
    assign sample_tick = half_tick && !sclk;
    assign shift_tick = half_tick && sclk && (bit_counter < 4'd8);

    // STATUS OUTPUT LOGIC
    always @(*) begin
        // Default outputs
        busy = 1'b0;
        done = 1'b0;
        cs_n = 1'b1;

        case (state)

            IDLE: begin
                busy = 1'b0;
                done = 1'b0;
                cs_n = 1'b1;
            end

            SETUP: begin
                busy = 1'b1;
                done = 1'b0;
                cs_n = 1'b0;
            end

            TRANSFER: begin
                busy = 1'b1;
                done = 1'b0;
                cs_n = 1'b0;
            end

            FINISH: begin
                busy = 1'b0;
                done = 1'b1;
                cs_n = 1'b1;
            end

            default: begin
                busy = 1'b0;
                done = 1'b0;
                cs_n = 1'b1;
            end

        endcase
    end

    // RECEIVED DATA STORAGE
    always @(posedge clk) begin
        if (rst) begin
            rx_data <= 0;
        end
        else if (sample_tick && bit_counter == 4'd7) begin
            rx_data <= {rx_shift_reg[6:0], miso};
        end
    end

endmodule
