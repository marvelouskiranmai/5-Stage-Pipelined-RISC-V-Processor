// Code your testbench here
// or browse Examples
`timescale 1ns/1ps

module tb_cpu;
  logic clk, reset;

  cpu_top dut(.clk(clk), .reset(reset));

  always #5 clk = ~clk;

  initial begin
    $dumpfile("cpu_top.vcd");
    $dumpvars(0, tb_cpu);

    $display("Simulation started");
    clk = 0;
    reset = 1;
    #10 reset = 0;
    #100 $finish;
  end
endmodule
