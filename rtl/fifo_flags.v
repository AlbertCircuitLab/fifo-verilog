module fifo_flags(
    input clk, rst, wr_en, rd_en,
    input [7:0] wdata,
    output [7:0] rdata,
    output full, empty
);
    reg [7:0] mem [0:3];
    reg [2:0] wr_ptr, rd_ptr;
    wire wr_ok, rd_ok;

    assign empty = (wr_ptr == rd_ptr);
    assign full  = (wr_ptr[1:0] == rd_ptr[1:0]) && (wr_ptr[2] != rd_ptr[2]);
    assign wr_ok = wr_en && !full;
    assign rd_ok = rd_en && !empty;
    assign rdata = mem[rd_ptr[1:0]];

    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
        end
        else begin
            if (wr_ok) begin
                mem[wr_ptr[1:0]] <= wdata;
                wr_ptr           <= wr_ptr + 3'd1;
            end
            if (rd_ok)
               rd_ptr <= rd_ptr + 3'd1;
        end
    end
endmodule