----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 02/18/2026 05:26:02 PM
-- Design Name: 
-- Module Name: MainBoard - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Based on 1bit-CPU by naoto64: https://github.com/naoto64/1bit-CPU/tree/main
--
-- Features:
--   1 Hz clock
--   1 bit bus
--   2 bit address space
--   4 bit ROM
--
-- Left switch (ROM bits 0 and 2): Controls MUX to choose whether to update Reg A or PC  
-- Right switch (ROM bits 1 and 3): Controls second XOR operand or sets destination PC address
--
-- LR
-- 00: MUX=0, RA=RA^0=RA,  PC=!PC
-- 01: MUX=0, RA=RA^1=!RA, PC=!PC
-- 10: MUX=1, RA=RA,       PC=0
-- 11: MUX=1, RA=RA,       PC=1
--
-- In regular words:  
-- OFF, OFF will preserve the value of A and advance PC (0->1, 1->0)  
-- OFF,  ON will invert the value of A (0->1, 1->0) and advance PC (0->1, 1->0)  
--  ON, OFF will preserve the value of A and set PC to 0  
--  ON,  ON will preserve the value of A and set PC to 1  
--
-- 01 23 | Function | Looped C equivalent | Description
-- ----- | -------- | ------------------- | -----------------------------------
-- 00 00 | NOP, NOP | void; void;         | Do nothing
-- 00 01 | NOP, INV | void; a=!a;         | Half frequency blink
-- 00 10 | NOP, NOP | void; void;         | Do nothing
-- 00 11 | NOP, HLT | void; while(1);     | Halt forever
-- 01 00 | INV, NOP | a=!a; void;         | Half frequency blink
-- 01 01 | INV, INV | a=!a; a=!a;         | Maximum frequency blink
-- 01 10 | INV, NOP | a=!a; void;         | Half frequency blink
-- 01 11 | INV, HLT | a=!a; while(1);     | Usually one state change, then halt
-- 10 00 | HLT, NOP | while(1); void;     | Halt forever
-- 10 01 | HLT, INV | while(1); a=!a;     | At most one state change, then halt
-- 10 10 | HLT, NOP | while(1); void;     | Halt forever
-- 10 11 | HLT, HLT | while(1); while(1); | Halt forever
-- 11 00 | NOP, NOP | void; void;         | Do nothing
-- 11 01 | NOP, INV | void; a=!a;         | Half frequency blink
-- 11 10 | NOP, NOP | void; void;         | Do nothing
-- 11 11 | NOP, HLT | void; while(1);     | Halt forever

entity Top is
    Port ( switch : in std_logic_vector(3 downto 0);
           reset : in std_logic;
           clk : in std_logic;
           led : out std_logic_vector(3 downto 0));
end Top;

architecture Behavioral of Top is
    Constant CLK_IN_HZ : natural := 100_000_000;
    Constant LED_REG_A : natural := 0;
    Constant LED_PROGC : natural := 1;
    Constant LED_CLOCK : natural := 2;
    Constant LED_POWER : natural := 3;
    
    signal reg_a : std_logic;
    signal reg_pc : std_logic;
    signal s_mux : std_logic_vector(1 downto 0);
    signal s_switch : std_logic_vector(1 downto 0);
    signal clk_div : unsigned (32 downto 0);
    signal clk_en : std_logic;

begin
    process (clk, reset, clk_div)
    begin
        -- why does putting the clk_div update here
        -- cause synthesis to yield an empty design?
        -- clk_div <= clk_div + 1;

        if (reset = '1') then
            reg_a <= '0';
            reg_pc <= '0';
            clk_div <= (others => '0');
            clk_en <= '0';

        elsif (rising_edge(clk) and (clk_div = (CLK_IN_HZ - 1))) then
            clk_div <= (others => '0');
            clk_en <= not clk_en;
            if (clk_en = '1') then
                reg_a <= s_mux(0);
                reg_pc <= s_mux(1);
            end if;
        end if;

        clk_div <= clk_div + 1;
    end process;

    s_switch(0) <= (switch(0) and reg_pc) or (switch(2) and (not reg_pc));
    s_switch(1) <= (switch(1) and reg_pc) or (switch(3) and (not reg_pc));

    s_mux(0) <=
        (reg_a xor s_switch(1)) when s_switch(0) = '1' else
        reg_a;
    s_mux(1) <=
        (not reg_pc) when s_switch(0) = '1' else
        s_switch(1);

    led(LED_REG_A) <= reg_a;
    led(LED_PROGC) <= reg_pc;
    led(LED_CLOCK) <= clk_en;
    led(LED_POWER) <= '1';

end Behavioral;
