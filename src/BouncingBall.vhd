library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity bouncing_ball_top is
    Port (
        clk    : in  STD_LOGIC;
        reset  : in  STD_LOGIC;
        vga_hs : out STD_LOGIC;
        vga_vs : out STD_LOGIC;
        vga_r  : out STD_LOGIC_VECTOR(3 downto 0);
        vga_g  : out STD_LOGIC_VECTOR(3 downto 0);
        vga_b  : out STD_LOGIC_VECTOR(3 downto 0)
    );
end bouncing_ball_top;

architecture Behavioral of bouncing_ball_top is

    component clk_wiz_0
        Port (clk_in1 : in  STD_LOGIC;
              reset   : in  STD_LOGIC;
              locked  : out STD_LOGIC;
              clk_out1: out STD_LOGIC
        );
    end component;

    component vga_controller
        Port (
            clk_25MHz : in  STD_LOGIC;
            reset     : in  STD_LOGIC;
            hsync     : out STD_LOGIC;
            vsync     : out STD_LOGIC;
            hcount    : out integer range 0 to 799;
            vcount    : out integer range 0 to 524;
            video_on  : out STD_LOGIC
        );
    end component;

    component ball_engine
        Generic (
            BALL_R  : integer;
            SCREEN_W: integer;
            SCREEN_H: integer
        );
        Port (
            clk    : in  STD_LOGIC;
            reset  : in  STD_LOGIC;
            vsync  : in  STD_LOGIC;
            ball_x : out integer range 0 to SCREEN_W -1;
            ball_y : out integer range 0 to SCREEN_H -1
        );
    end component;

    signal clk_25      : STD_LOGIC;
    signal clk_locked  : STD_LOGIC;
    signal pixel_reset : STD_LOGIC;
    
    signal ext_reset_sync : STD_LOGIC_VECTOR(1 downto 0) := "11";
    signal lock_reset_sync : STD_LOGIC_VECTOR(1 downto 0) := "11";
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of ext_reset_sync : signal is "TRUE";
    attribute ASYNC_REG of lock_reset_sync : signal is "TRUE";
    
    signal hsync_s     : STD_LOGIC;
    signal vsync_s     : STD_LOGIC;
    signal h_cnt       : integer range 0 to 799;
    signal v_cnt       : integer range 0 to 524;
    signal video_on    : STD_LOGIC;
    signal ball_x_s    : integer range 0 to 639;
    signal ball_y_s    : integer range 0 to 479;
    
    --signal reset_req   : STD_LOGIC;
    --signal reset_sync  : STD_LOGIC_VECTOR(1 downto 0) := "11";
    --attribute ASYNC_REG : string;
    --attribute ASYNC_REG of reset_sync : signal is "TRUE";
    
    -- Daire ici kontrol icin
--    signal dx        : integer range -800 to 800;
--    signal dy        : integer range -525 to 525;
--    signal dist_sq   : integer range 0 to 1000000;--915000 e maks deger icin guvenli ust sinir
--    signal in_ball   : STD_LOGIC;
    
-- 1.Aşaa Koordinat Farklılıkları
    signal dx_s1 : signed(10 downto 0);
    signal dy_s1 : signed(10 downto 0);
-- 2.Aşama Çarpma işlemi
    signal dx_sq_s2 : signed(21 downto 0);
    signal dy_sq_s2 : signed(21 downto 0);
-- 3.Aşama Çıktıların registerlanması
    signal dx_sq_s3 : signed(21 downto 0);
    signal dy_sq_s3 : signed(21 downto 0);
-- 4.Aşama Karesel Mesafe
    signal dist_sq_s4 : signed(22 downto 0);
-- 5.Aşama Kontrol Sinyallerinin Hizalanması
    signal hs_pipe : STD_LOGIC_VECTOR(3 downto 0);
    signal vs_pipe : STD_LOGIC_VECTOR(3 downto 0);
    signal de_pipe : STD_LOGIC_VECTOR(3 downto 0);

    constant BALL_R  : integer := 20;

begin

-----------------------------------------------------------------------------------------------
--    reset_req <= reset OR (not clk_locked);
    
--    process(clk_25, reset_req)
--    begin
--        if reset_req = '1' then
--            reset_sync <= "11";
--        elsif rising_edge(clk_25) then
--            reset_sync <= reset_sync(0) & '0';
--        end if;
--    end process;
    
--    pixel_reset <= reset_sync(1);
-----------------------------------------------------------------------------------------------
--Harici reset senkronizasyonu
process(clk_25, reset)
begin
    if reset = '1' then
        ext_reset_sync <= "11";
    elsif rising_edge(clk_25) then
        ext_reset_sync <= ext_reset_sync(0) & '0';
    end if;
end process;

--MMCM lock reset senkronizasyonu
process(clk_25, clk_locked)
begin
    if clk_locked = '0' then
        lock_reset_sync <= "11";
    elsif rising_edge(clk_25) then
        lock_reset_sync <= lock_reset_sync(0) & '0';
    end if;
end process;

pixel_reset <= ext_reset_sync(1) OR lock_reset_sync(1);
-----------------------------------------------------------------------------------------------

    U_CLK : clk_wiz_0
        port map (clk_in1   => clk,
                  reset     => reset,
                  locked    => clk_locked,
                  clk_out1  => clk_25
        );

    U_VGA : vga_controller
        port map (
            clk_25MHz => clk_25, 
            reset => pixel_reset,
            hsync => hsync_s, 
            vsync => vsync_s,
            hcount => h_cnt, 
            vcount => v_cnt,
            video_on => video_on
        );

    U_BALL : ball_engine
        generic map (BALL_R => BALL_R, SCREEN_W => 640, SCREEN_H => 480)
        port map (
            clk => clk_25, reset => pixel_reset,
            vsync => vsync_s,
            ball_x => ball_x_s, ball_y => ball_y_s
        );

------ Piksel topun icinde mi --> daire denklemi------------------------------------------
--    dx      <= h_cnt - ball_x_s;
--    dy      <= v_cnt - ball_y_s;
--    dist_sq <= dx * dx + dy * dy;
--    in_ball <= '1' when (dist_sq <= BALL_R * BALL_R) else '0';

--    -- Renk
--    process(video_on, in_ball)
--    begin
--        if video_on = '0' then
--            -- Blanking
--            vga_r <= "0000"; vga_g <= "0000"; vga_b <= "0000";
--        elsif in_ball = '1' then
--            -- Top: kirmizi
--            vga_r <= "1111"; vga_g <= "0010"; vga_b <= "0010";
--        else
--            -- Arka plan: koyu mavi
--            vga_r <= "0000"; vga_g <= "0000"; vga_b <= "0100";
--        end if;
--    end process;

--    vga_hs <= hsync_s;
--    vga_vs <= vsync_s;
--------------------------------------------------------------------------------------------
-- Pipelined Circle Rendering
process(clk_25)
begin
    if rising_edge(clk_25) then
        if pixel_reset = '1' then

            -- Stage 1
            dx_s1 <= (others => '0');
            dy_s1 <= (others => '0');

            -- Stage 2
            dx_sq_s2 <= (others => '0');
            dy_sq_s2 <= (others => '0');

            -- Stage 3
            dx_sq_s3 <= (others => '0');
            dy_sq_s3 <= (others => '0');

            -- Stage 4
            dist_sq_s4 <= (others => '0');

            -- Control signals
            hs_pipe <= (others => '1');
            vs_pipe <= (others => '1');
            de_pipe <= (others => '0');

            -- VGA outputs
            vga_hs <= '1';
            vga_vs <= '1';

            vga_r <= "0000";
            vga_g <= "0000";
            vga_b <= "0000";

        else

            -- STAGE 1: Subtraction
            dx_s1 <= to_signed(h_cnt, 11) -
                     to_signed(ball_x_s, 11);

            dy_s1 <= to_signed(v_cnt, 11) -
                     to_signed(ball_y_s, 11);


            -- STAGE 2: Multiplication
            dx_sq_s2 <= dx_s1 * dx_s1;
            dy_sq_s2 <= dy_s1 * dy_s1;


            -- STAGE 3: Product registers
            dx_sq_s3 <= dx_sq_s2;
            dy_sq_s3 <= dy_sq_s2;


            -- STAGE 4: Addition
            dist_sq_s4 <= resize(dx_sq_s3, 23) +
                          resize(dy_sq_s3, 23);


            -- Control signal pipeline
            hs_pipe <= hs_pipe(2 downto 0) & hsync_s;
            vs_pipe <= vs_pipe(2 downto 0) & vsync_s;
            de_pipe <= de_pipe(2 downto 0) & video_on;


            -- STAGE 5: Registered VGA output
            vga_hs <= hs_pipe(3);
            vga_vs <= vs_pipe(3);

            if de_pipe(3) = '0' then

                -- Blanking
                vga_r <= "0000";
                vga_g <= "0000";
                vga_b <= "0000";

            elsif dist_sq_s4 <=
                  to_signed(BALL_R * BALL_R, 23) then

                -- Ball
                vga_r <= "1111";
                vga_g <= "0010";
                vga_b <= "0010";

            else

                -- Background
                vga_r <= "0000";
                vga_g <= "0000";
                vga_b <= "0100";

            end if;
        end if;
    end if;
end process;






end Behavioral;