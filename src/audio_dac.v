// First-order sigma-delta 1-bit DAC for analog audio output.
//
// Takes a signed 16-bit sample and outputs a bit stream whose density of 1s
// follows the sample: -32768 -> always 0, 0 -> 50%, +32767 -> almost always 1.
// Clocked at the SNES mclk (~21.5 MHz), so the noise lies far above the audio
// band. The output needs an RC low-pass filter (the UzeTang Board uses
// 1k / 10n, ~16 kHz) and a DC-blocking capacitor before the line input.
module audio_dac (
    input             clk,
    input      [15:0] sample,      // signed PCM sample, held between updates
    output reg        dout = 1'b0
);

reg [16:0] acc = 17'd0;

always @(posedge clk) begin
    // signed -> offset binary, then accumulate; the carry out is the output bit
    acc  <= {1'b0, acc[15:0]} + {1'b0, sample ^ 16'h8000};
    dout <= acc[16];
end

endmodule
