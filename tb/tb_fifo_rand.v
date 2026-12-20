module tb_fifo_rand;
    reg clk = 0, rst, wr_en, rd_en;
    reg [7:0] wdata;
    wire [7:0] rdata;
    wire full, empty;

    reg [7:0] model [0:3];      // reference model: the front item is model[0]
    integer count;              // how many items the model holds
    reg w_ok, r_ok;             // were the write and the read allowed this tick?
    integer i, errors, full_ticks, empty_ticks;

    fifo_flags dut (.clk(clk), .rst(rst), .wr_en(wr_en), .rd_en(rd_en),
                    .wdata(wdata), .rdata(rdata), .full(full), .empty(empty));

    always #5 clk = ~clk;

    initial begin
        errors = 0; count = 0; full_ticks = 0; empty_ticks = 0;
        rst = 1; wr_en = 0; rd_en = 0; wdata = 8'h00;
        @(negedge clk);
        @(negedge clk);
        rst = 0;

        for (i = 0; i < 10000; i = i + 1) begin
            // 1. random inputs
            wr_en = $random;
            rd_en = $random;
            wdata = $random;

            // 2. what is allowed, judged by the count BEFORE this tick
            w_ok = wr_en && (count < 4);
            r_ok = rd_en && (count > 0);

            // 3. update the reference model: read first, then write
            if (r_ok) begin
                model[0] = model[1];
                model[1] = model[2];
                model[2] = model[3];
                count = count - 1;
            end
            if (w_ok) begin
                model[count] = wdata;
                count = count + 1;
            end

            // 4. let the DUT take its clock edge, then compare
            @(negedge clk);
            if (full !== (count ==4) || empty !== (count == 0) ||
                (count > 0 && rdata !== model[0])) begin
                errors = errors + 1;
                if (errors <= 5)
                    $display("FAIL at tick %0d: got full=%b empty=%b rdata=%h | model count=%0d front=%h",
                             i, full, empty, rdata, count, model[0]);
            end

            if (count == 4) full_ticks  = full_ticks + 1;
            if (count == 0) empty_ticks = empty_ticks + 1;
        end

        if (errors == 0)
            $display("PASS: 10000 ticks, full %0d times, empty %0d times", full_ticks, empty_ticks);
        else
            $display("FAILED: %0d errors", errors);
        $finish;
    end
endmodule