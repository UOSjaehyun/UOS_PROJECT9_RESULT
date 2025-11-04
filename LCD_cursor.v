module LCD_cursor(rst, clk, LCD_E, LCD_RS, LCD_RW, LCD_DATA, LED_out, number_btn, control_btn, dip_sw2);
input rst, clk;
input [9:0] number_btn;
input [1:0] control_btn;
input dip_sw2;

wire [9:0] number_btn_t;
wire [1:0] control_btn_t;

oneshot_universal #(.WIDTH(12)) O1(clk, rst, {number_btn[9:0],control_btn[1:0]}, {number_btn_t[9:0],control_btn_t[1:0]});

output LCD_E, LCD_RS, LCD_RW;
output reg [7:0] LCD_DATA;
output reg [7:0] LED_out;

wire LCD_E;
reg LCD_RS, LCD_RW;

reg [3:0] state;
parameter DELAY       = 4'b0000,
          FUNCTION_SET= 4'b0001,
          DISP_ONOFF  = 4'b0010,
          ENTRY_MODE  = 4'b0011,
          SET_ADDRESS = 4'b0100,
          DELAY_T     = 4'b0101,
          WRITE       = 4'b0110,
          CURSOR      = 4'b0111,
          LINE_SEL    = 4'b1000;

reg [7:0] cnt;
reg [6:0] ddram_addr;
reg cur_line;

always @(posedge clk or negedge rst) begin
    if(!rst) begin
        state <= DELAY;
        LED_out <= 8'b0000_0000;
        ddram_addr <= 7'h00;
        cur_line <= 1'b0;
    end else begin
        case(state)
            DELAY: begin
                if(cnt == 8'd70) state <= FUNCTION_SET;
                LED_out <= 8'b1000_0000;
            end
            FUNCTION_SET: begin
                if(cnt == 8'd30) state <= DISP_ONOFF;
                LED_out <= 8'b0100_0000;
            end
            DISP_ONOFF: begin
                if(cnt == 8'd30) state <= ENTRY_MODE;
                LED_out <= 8'b0010_0001;
            end
            ENTRY_MODE: begin
                if(cnt == 8'd30) state <= SET_ADDRESS;
                LED_out <= 8'b0001_0000;
            end
            SET_ADDRESS: begin
                if(cnt == 8'd100) state <= DELAY_T;
                LED_out <= 8'b0000_1000;
            end
            DELAY_T: begin
                state <= (dip_sw2 != cur_line) ? LINE_SEL :
                         (|number_btn_t ? WRITE :
                         (|control_btn_t ? CURSOR : DELAY_T));
                LED_out <= 8'b0000_0100;
            end
            WRITE: begin
                if(cnt == 8'd30) state <= DELAY_T;
                LED_out <= 8'b0000_0010;
            end
            CURSOR: begin
                if(cnt == 8'd30) state <= DELAY_T;
                LED_out <= 8'b0000_0001;
            end
            LINE_SEL: begin
                if(cnt == 8'd30) begin
                    state <= DELAY_T;
                    cur_line <= dip_sw2;
                end
                LED_out <= 8'b0000_0110;
            end
        endcase
    end
end

always @(posedge clk or negedge rst) begin
    if(!rst) cnt <= 8'd0;
    else begin
        case(state)
            DELAY:        cnt <= (cnt >= 8'd70)  ? 8'd0 : cnt + 1'b1;
            FUNCTION_SET: cnt <= (cnt >= 8'd30)  ? 8'd0 : cnt + 1'b1;
            DISP_ONOFF:   cnt <= (cnt >= 8'd30)  ? 8'd0 : cnt + 1'b1;
            ENTRY_MODE:   cnt <= (cnt >= 8'd30)  ? 8'd0 : cnt + 1'b1;
            SET_ADDRESS:  cnt <= (cnt >= 8'd100) ? 8'd0 : cnt + 1'b1;
            DELAY_T:      cnt <= 8'd0;
            WRITE:        cnt <= (cnt >= 8'd30)  ? 8'd0 : cnt + 1'b1;
            CURSOR:       cnt <= (cnt >= 8'd30)  ? 8'd0 : cnt + 1'b1;
            LINE_SEL:     cnt <= (cnt >= 8'd30)  ? 8'd0 : cnt + 1'b1;
        endcase
    end
end

always @(posedge clk or negedge rst) begin
    if(!rst) {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_0001;
    else begin
        case(state)
            FUNCTION_SET: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0011_1000;
            DISP_ONOFF:   {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_1111;
            ENTRY_MODE:   {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_0110;
            SET_ADDRESS:  {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_0010;
            DELAY_T:      {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_1111;
            WRITE: begin
                if(cnt == 8'd20) begin
                    case(number_btn_t)
                        10'b1000_0000_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0001;
                        10'b0100_0000_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0010;
                        10'b0010_0000_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0011;
                        10'b0001_0000_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0100;
                        10'b0000_1000_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0101;
                        10'b0000_0100_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0110;
                        10'b0000_0010_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0111;
                        10'b0000_0001_00: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_1000;
                        10'b0000_0000_10: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_1001;
                        10'b0000_0000_01: {LCD_RS, LCD_RW, LCD_DATA} <= 10'b1_0_0011_0000;
                    endcase
                    if(ddram_addr == 7'h0F) ddram_addr <= 7'h00;
                    else if(ddram_addr == 7'h4F) ddram_addr <= 7'h40;
                    else ddram_addr <= ddram_addr + 1'b1;
                end else {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_1111;
            end
            CURSOR: begin
                if(cnt == 8'd20) begin
                    case(control_btn_t)
                        2'b10: begin
                            {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0001_0000;
                            if(ddram_addr == 7'h00) ddram_addr <= 7'h0F;
                            else if(ddram_addr == 7'h40) ddram_addr <= 7'h4F;
                            else ddram_addr <= ddram_addr - 1'b1;
                        end
                        2'b01: begin
                            {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0001_0100;
                            if(ddram_addr == 7'h0F) ddram_addr <= 7'h00;
                            else if(ddram_addr == 7'h4F) ddram_addr <= 7'h40;
                            else ddram_addr <= ddram_addr + 1'b1;
                        end
                    endcase
                end else {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_1111;
            end
            LINE_SEL: begin
                if(cnt == 8'd20) begin
                    ddram_addr <= { (dip_sw2 ? 1'b1 : 1'b0), 3'b000, ddram_addr[3:0] };
                    {LCD_RS, LCD_RW, LCD_DATA} <= {1'b0,1'b0,8'h80 | { (dip_sw2 ? 1'b1 : 1'b0), 3'b000, ddram_addr[3:0] }};
                end else {LCD_RS, LCD_RW, LCD_DATA} <= 10'b0_0_0000_1111;
            end
        endcase
    end
end

assign LCD_E = clk;
endmodule
