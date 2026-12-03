module imem #(
    parameter IMEM_FILE = "../sw/hex/isa_4b.hex"
)(
    input  logic [31:0] pc,
    output logic [31:0] instr
);
    logic [31:0] mem [0:2047];

    initial $readmemh(IMEM_FILE, mem);

    reg [8*256-1:0] fname;
    initial begin
        #0;
        if ($value$plusargs("IMEM=%s", fname)) begin
            $display("[IMEM] load program: %0s", fname);
            $readmemh(fname, mem);
        end
    end

    always_comb begin
        instr = mem[pc[12:2]];
    end
endmodule
