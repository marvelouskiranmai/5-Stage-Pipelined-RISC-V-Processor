module if_id (
  input  logic        clk,
  input  logic        reset,
  input  logic [31:0] pc_in,
  input  logic [31:0] instr_in,
  output logic [31:0] pc_out,
  output logic [31:0] instr_out
);
  always_ff @(posedge clk) begin
    if (reset) begin
      pc_out    <= 32'd0;
      instr_out <= 32'd0;
    end else begin
      pc_out    <= pc_in;
      instr_out <= instr_in;
    end
  end
endmodule
module reg_file (
  input  logic        clk,
  input  logic        we,
  input  logic [4:0]  rs1,
  input  logic [4:0]  rs2,
  input  logic [4:0]  rd,
  input  logic [31:0] wd,
  output logic [31:0] rd1,
  output logic [31:0] rd2
);
  logic [31:0] regs [0:31];

  assign rd1 = (rs1 == 0) ? 32'd0 : regs[rs1];
  assign rd2 = (rs2 == 0) ? 32'd0 : regs[rs2];

  always_ff @(posedge clk) begin
    if (we && rd != 0)
      regs[rd] <= wd;
  end
endmodule

module id_ex (
  input  logic        clk,
  input  logic        reset,
  input  logic [31:0] rd1_in,
  input  logic [31:0] imm_in,
  input  logic [4:0]  rd_in,
  output logic [31:0] rd1_out,
  output logic [31:0] imm_out,
  output logic [4:0]  rd_out
);
  always_ff @(posedge clk) begin
    if (reset) begin
      rd1_out <= 32'd0;
      imm_out <= 32'd0;
      rd_out  <= 5'd0;
    end else begin
      rd1_out <= rd1_in;
      imm_out <= imm_in;
      rd_out  <= rd_in;
    end
  end
endmodule

module alu (
  input  logic [31:0] a,
  input  logic [31:0] b,
  output logic [31:0] result
);
  assign result = a + b;   // ADD / ADDI
endmodule
module ex_wb (
  input  logic        clk,
  input  logic        reset,
  input  logic [31:0] alu_in,
  input  logic [4:0]  rd_in,
  output logic [31:0] alu_out,
  output logic [4:0]  rd_out
);
  always_ff @(posedge clk) begin
    if (reset) begin
      alu_out <= 32'd0;
      rd_out  <= 5'd0;
    end else begin
      alu_out <= alu_in;
      rd_out  <= rd_in;
    end
  end
endmodule
module cpu_top (
  input logic clk,
  input logic reset
);

  // IF stage
  logic [31:0] pc, instr;
  always_ff @(posedge clk) begin
    if (reset) pc <= 0;
    else pc <= pc + 4;
  end

  logic [31:0] imem [0:15];
  initial begin
    imem[0] = 32'h00100093; // ADDI x1, x0, 1
    imem[1] = 32'h00200113; // ADDI x2, x0, 2
    imem[2] = 32'h00000033; // NOP
  end
  assign instr = imem[pc[5:2]];

  // IF/ID
  logic [31:0] ifid_instr;
  if_id IFID (.clk(clk), .reset(reset), .pc_in(pc),
              .instr_in(instr), .pc_out(), .instr_out(ifid_instr));

  // ID stage
  logic [4:0] rs1, rd;
  assign rs1 = ifid_instr[19:15];
  assign rd  = ifid_instr[11:7];

  logic [31:0] imm_i;
  assign imm_i = {{20{ifid_instr[31]}}, ifid_instr[31:20]};

  logic [31:0] rd1;
  reg_file RF (
    .clk(clk),
    .we(wb_rd != 0),
    .rs1(rs1),
    .rs2(5'd0),
    .rd(wb_rd),
    .wd(wb_data),
    .rd1(rd1),
    .rd2()
  );

  // ID/EX
  logic [31:0] idex_rd1, idex_imm;
  logic [4:0]  idex_rd;
  id_ex IDEX (
    .clk(clk), .reset(reset),
    .rd1_in(rd1), .imm_in(imm_i), .rd_in(rd),
    .rd1_out(idex_rd1), .imm_out(idex_imm), .rd_out(idex_rd)
  );

  // EX
  logic [31:0] alu_result;
  alu EX (.a(idex_rd1), .b(idex_imm), .result(alu_result));

  // EX/WB
  logic [31:0] wb_data;
  logic [4:0]  wb_rd;
  ex_wb EXWB (
    .clk(clk), .reset(reset),
    .alu_in(alu_result), .rd_in(idex_rd),
    .alu_out(wb_data), .rd_out(wb_rd)
  );

endmodule

