module tb_fifo_flags;
    reg clk = 0, rst, wr_en, rd_en;
    reg [7:0] wdata;
    wire [7:0] rdata;
    wire full, empty;
    integer errors;

    fifo_flags dut (.clk(clk), .rst(rst), .wr_en(wr_en), .rd_en(rd_en),
                    .wdata(wdata), .rdata(rdata), .full(full), .empty(empty));

    always #5 clk = ~clk;

    // tick(wr_en, wdata, rd_en,  exp_full, exp_empty,  check_data, exp_data)
    task tick(input w, input [7:0] d, input r,
              input exp_full, input exp_empty,
              input check_data, input [7:0] exp_data);
        begin
            wr_en = w; wdata = d; rd_en = r;
            @(negedge clk);
            if (full !== exp_full || empty !== exp_empty ||
                (check_data && rdata !== exp_data)) begin
                errors = errors + 1;
                $display("FAIL: wr=%b d=%h rd=%b | got full=%b empty=%b rdata=%h | expected full=%b empty=%b rdata=%h",
                         w, d, r, full, empty, rdata, exp_full, exp_empty, exp_data);
            end
        end
    endtask

    initial begin
        errors = 0;
        rst = 1; wr_en = 0; rd_en = 0; wdata = 8'h00;
        @(negedge clk);
        @(negedge clk);
        rst = 0;

        tick(0, 8'h00, 0,  0, 1,  0, 8'h00);   // idle after reset: empty
        tick(1, 8'hAA, 0,  0, 0,  1, 8'hAA);   // write AA
        tick(1, 8'hBB, 0,  0, 0,  1, 8'hAA);   // write BB
        tick(1, 8'hCC, 0,  0, 0,  1, 8'hAA);   // write CC
        tick(1, 8'hDD, 0,  1, 0,  1, 8'hAA);   // write DD: now full
        tick(1, 8'hEE, 0,  1, 0,  1, 8'hAA);   // write EE: refused (full)
        tick(0, 8'h00, 1,  0, 0,  1, 8'hBB);   // read: front is now BB
        tick(0, 8'h00, 1,  0, 0,  1, 8'hCC);   // read: front is now CC
        tick(0, 8'h00, 1,  0, 0,  1, 8'hDD);   // read: front is now DD
        tick(0, 8'h00, 1,  0, 1,  0, 8'h00);   // read: now empty
        tick(0, 8'h00, 1,  0, 1,  0, 8'h00);   // read: refused (empty)
        tick(1, 8'hFF, 1,  0, 0,  1, 8'hFF);   // write + read: write happens, read refused
       
        tick(1, 8'h11, 0,  0, 0,  1, 8'hFF);   // 13: write 11
tick(1, 8'h22, 0,  0, 0,  1, 8'hFF);   // 14: write 22
tick(1, 8'h33, 0,  1, 0,  1, 8'hFF);   // 15: write 33, FIFO is now full
tick(1, 8'h44, 1,  0, 0,  1, 8'h11);   // 16: write 44 AND read while full: write refused
tick(0, 8'h00, 1,  0, 0,  1, 8'h22);   // 17: read
tick(0, 8'h00, 1,  0, 0,  1, 8'h33);   // 18: read
tick(0, 8'h00, 1,  0, 1,  0, 8'h00);   // 19: read, now empty
        if (errors == 0) $display("PASS");
        else             $display("FAILED: %0d errors", errors);
        $finish;
    end
endmodule