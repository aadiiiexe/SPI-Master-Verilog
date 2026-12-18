`timescale 1ns / 1ps

module spi_master_tb;

    // TESTBENCH SIGNALS
    reg clk;
    reg rst;
    reg start;
    reg [7:0] tx_data;
    reg miso;

    wire sclk;
    wire cs_n;
    wire mosi;
    wire [7:0] rx_data;
    wire busy;
    wire done;

    // TEST CONFIGURATION
    reg [7:0] slave_response;
    integer slave_bit_index;
    integer tx_bit_index;
    integer errors;

    // DUT INSTANTIATION
    spi_master #(
        .CLKS_PER_HALF(25)
    ) DUT (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tx_data(tx_data),
        .miso(miso),
        .sclk(sclk),
        .cs_n(cs_n),
        .mosi(mosi),
        .rx_data(rx_data),
        .busy(busy),
        .done(done)
    );

    // 25 MHz CLOCK: 40 ns PERIOD
    initial begin
        clk = 0;
        forever #20 clk = ~clk;
    end

    // SIMULATED SPI SLAVE: MODE 0, MSB FIRST
    // Present the first MISO bit when CS is asserted.
    always @(negedge cs_n) begin
        slave_bit_index = 0;
        miso = slave_response[7];
    end

    // Prepare subsequent MISO bits on falling SCLK edges.
    always @(negedge sclk) begin
        if (cs_n == 1'b0) begin
            if (slave_bit_index < 7) begin
                slave_bit_index = slave_bit_index + 1;
                miso = slave_response[7 - slave_bit_index];
            end
        end
    end

    // CHECK TRANSMITTED MOSI DATA ON RISING SCLK EDGES.
    always @(posedge sclk) begin
        if (cs_n == 1'b0) begin
            #1;
            if (tx_bit_index < 8) begin
                if (mosi !== tx_data[7 - tx_bit_index]) begin
                    $display("TX ERROR: Bit %0d, Expected=%b, Actual=%b",
                             tx_bit_index,
                             tx_data[7 - tx_bit_index],
                             mosi);
                    errors = errors + 1;
                end
                else begin
                    $display("TX PASS: Bit %0d = %b",
                             tx_bit_index, mosi);
                end
                tx_bit_index = tx_bit_index + 1;
            end
        end
    end

    // MAIN TEST
    initial begin
        rst = 1;
        start = 0;
        tx_data = 8'hA5;
        slave_response = 8'h3C;
        miso = 0;

        slave_bit_index = 0;
        tx_bit_index = 0;
        errors = 0;

        $display("--------------------------------");
        $display("SPI MASTER TEST STARTED");
        $display("--------------------------------");

        // Apply reset.
        #100;
        @(negedge clk);
        rst = 0;

        // Issue a one-cycle start request.
        @(negedge clk);
        start = 1;
        @(negedge clk);
        start = 0;

        // Wait for transaction completion.
        wait(done === 1'b1);
        #1;

        $display("--------------------------------");
        $display("SPI TRANSACTION COMPLETED");
        $display("--------------------------------");

        // Check received data.
        if (rx_data !== slave_response) begin
            $display("RX ERROR: Expected=%h, Actual=%h",
                     slave_response, rx_data);
            errors = errors + 1;
        end
        else begin
            $display("RX PASS: Expected=%h, Received=%h",
                     slave_response, rx_data);
        end

        // Check transmitted bit count.
        if (tx_bit_index != 8) begin
            $display("TX ERROR: Expected 8 bits, observed %0d",
                     tx_bit_index);
            errors = errors + 1;
        end

        // Check final output conditions.
        if (cs_n !== 1'b1 || busy !== 1'b0 || sclk !== 1'b0) begin
            $display("STATUS ERROR: Incorrect final output state");
            errors = errors + 1;
        end

        // Check DONE pulse deassertion.
        @(posedge clk);
        #1;
        if (done !== 1'b0) begin
            $display("DONE ERROR: Done did not return LOW");
            errors = errors + 1;
        end

        $display("--------------------------------");
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TEST FAILED: %0d errors", errors);
        $display("--------------------------------");

        $finish;
    end

    // SIMULATION TIMEOUT
    initial begin
        #100000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule
