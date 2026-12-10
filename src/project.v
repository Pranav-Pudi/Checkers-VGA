/*
 * Copyright (c) 2024 Renaldas Zioma
 * based on the VGA examples by Uri Shaked
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_Pranav_Pudi_project(
  input  wire [7:0] ui_in,    // Dedicated inputs
  output wire [7:0] uo_out,   // Dedicated outputs
  input  wire [7:0] uio_in,   // IOs: Input path
  output wire [7:0] uio_out,  // IOs: Output path
  output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
  input  wire       ena,      // always 1 when the design is powered, so you can ignore it
  input  wire       clk,      // clock
  input  wire       rst_n     // reset_n - low to reset
);
  // VGA signals
  wire hsync;
  wire vsync;
  wire [1:0] R;
  wire [1:0] G;
  wire [1:0] B;
  wire video_active;
  wire [9:0] pix_x;
  wire [9:0] pix_y;

  // Synchronously detect vsync rising edge on clk (eliminates second clock domain)
  reg vsync_d;
  reg [9:0] counter;
  always @(posedge clk) begin
    if (~rst_n) begin
      vsync_d <= 1'b0;
      counter <= 10'd0;
    end else begin
      vsync_d <= vsync;
      if (vsync && !vsync_d) begin
        counter <= counter + 10'd1;
      end
    end
  end

  // Fast shift-and-add approximations for /6 and *7
  wire [9:0] counter_div6  = (counter >> 3) + (counter >> 5);
  wire [9:0] counter_mult7 = (counter << 3) - counter;

  // animate layers
  /* verilator lint_off UNUSEDSIGNAL */
  wire [9:0] layer_a_x = pix_x + (counter << 4);
  wire [9:0] layer_a_y = pix_y + (counter << 1);

  wire [9:0] layer_b_x = pix_x + counter_mult7;
  wire [9:0] layer_b_y = pix_y + counter + (counter >> 1);

  wire [9:0] layer_c_x = pix_x + (counter << 2);
  wire [9:0] layer_c_y = pix_y + (counter >> 1);

  wire [9:0] layer_d_x = pix_x + (counter << 1);
  wire [9:0] layer_d_y = pix_y + (counter >> 2);

  wire [9:0] layer_e_x = pix_x + (counter >> 1);
  wire [9:0] layer_e_y = pix_y + counter_div6;
  /* verilator lint_on UNUSEDSIGNAL */

  //                    checker shape          * transparency using pixel dithering
  wire layer_a = (layer_a_x[8] ^ layer_a_y[8]) & ( pix_y[1] ^ pix_x[0]);
  wire layer_b = (layer_b_x[7] ^ layer_b_y[7]) & (~pix_y[0] ^ pix_x[1]);
  wire layer_c =  layer_c_x[6] ^ layer_c_y[6] ;
  wire layer_d =  layer_d_x[5] ^ layer_d_y[5] ;
  wire layer_e = (layer_e_x[4] ^ layer_e_y[4]) & ( pix_y[1] ^ pix_x[0]);

  wire [15:0] prod         = {10'd0, ~ui_in[5:0]} * {6'd0, counter};
  wire [15:0] color_a_prod = (prod >> 4) + (prod >> 6);
  wire [5:0]  color_a      = color_a_prod[5:0]; // color of the closest layer
  wire [5:0]  color_b      = color_a ^ 6'b00_00_10;
  wire [5:0]  color_c      = color_b & 6'b11_11_10;
  wire [5:0]  color_de     = color_c >> 4;      // color of the two farthest layers
                                                // the layer e also using dithering to darken the color

  assign {R, G, B} =
      video_active ?
        (layer_a ? color_a :
          (layer_b ? color_b : 
            (layer_c ? color_c : 
              (layer_d ? color_de :
                (layer_e ? color_de : 6'b00_00_00))))) : 6'b00_00_00;

  // TinyVGA PMOD
  assign uo_out = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};

  // Unused outputs assigned to 0.
  assign uio_out = 8'd0;
  assign uio_oe  = 8'd0;

  // Suppress unused signals warning
  wire _unused_ok = &{1'b0, ena, ui_in[7:6], uio_in, color_a_prod[15:6]};

  hvsync_generator hvsync_gen(
    .clk(clk),
    .reset(~rst_n),
    .hsync(hsync),
    .vsync(vsync),
    .display_on(video_active),
    .hpos(pix_x),
    .vpos(pix_y)
  );

endmodule
