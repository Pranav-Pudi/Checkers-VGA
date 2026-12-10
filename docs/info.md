<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

This Verilog module implements a hardware-accelerated 5-layer parallax scrolling checkerboard demo designed for Tiny Tapeout using the TinyVGA PMOD interface. It generates real-time 6-bit RGB video (2 bits per channel) without a frame buffer by computing layer positions, transparency dithering, and color palettes combinatorially on every pixel clock.

1. Timing & Frame Counter

• hvsync_generator: Drives standard VGA hsync, vsync, video_active, and current beam coordinates (pix_x, pix_y).
• Frame Counter (counter): A 10-bit register incremented on every rising edge of vsync (once per frame), providing smooth time-based animation across 1,024 frames before wrapping.

2. Parallax Layer Engine

Five independent checkerboard layers (layer_a through layer_e) are rendered from foreground to background. Depth is simulated by varying the checkerboard grid size (via bit-selection) and scroll velocity.

3. Dynamic Color & Compositing

• Color Generation:
	• color_a = (~ui_in[5:0] * counter) / 12 — Cycles colors dynamically over time, modulated by input switches ui_in[5:0].
	• color_b, color_c, and color_de are derived via bitwise XOR, masking, and right-shifting (>> 4) to create darker shades for distant layers.
• Priority Compositor: Pixels are evaluated strictly from front (layer_a) to back (layer_e). If no layer is active—or when video_active is low during blanking intervals—the output defaults to black (6'b00_00_00).

## How to test

1. **Connect the Hardware:** Plug a **TinyVGA PMOD** into the dedicated output port (`uo_out[7:0]`) of your Tiny Tapeout demo board, and connect a standard VGA cable from the PMOD to a VGA-compatible monitor.
2. **Configure the Clock:** Set the onboard clock (`clk`) to **25.175 MHz** (standard 640×480 @ 60 Hz VGA pixel clock; 25 MHz also works with most monitors).
3. **Reset and Run:** Power on the board, ensure the project is selected (`ena = 1`), and toggle `rst_n` low then high to initialize the frame counter and sync generator.
4. **Observe & Interact:**
   - You should immediately see **5 scrolling parallax checkerboard layers** moving at different speeds and depths across the screen.
   - Toggle the input DIP switches **`ui_in[5:0]`** in real time to change the color palette seed and cycle through different color combinations (`ui_in[7:6]` are unused).

## External hardware

- **TinyVGA PMOD** (connected to `uo_out[7:0]` for 6-bit RGB222 video and HSYNC/VSYNC output)
- **VGA Monitor & VGA Cable** (supporting 640×480 @ 60 Hz resolution)

