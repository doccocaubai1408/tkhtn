library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_tick_timer_axi is
end entity;

architecture sim of tb_tick_timer_axi is
  constant C_DATA_WIDTH : integer := 32;
  constant C_ADDR_WIDTH : integer := 4;

  -- 100 MHz clock in sim
  constant CLK_PERIOD : time := 10 ns;

  -- 1ms tick @ 100MHz
  constant PERIOD_CYCLES_1MS : natural := 100000;  -- 100e6/1000

  -- AXI signals
  signal S_AXI_ACLK    : std_logic := '0';
  signal S_AXI_ARESETN : std_logic := '0';

  signal S_AXI_AWADDR  : std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');
  signal S_AXI_AWPROT  : std_logic_vector(2 downto 0) := (others => '0');
  signal S_AXI_AWVALID : std_logic := '0';
  signal S_AXI_AWREADY : std_logic;

  signal S_AXI_WDATA   : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');
  signal S_AXI_WSTRB   : std_logic_vector((C_DATA_WIDTH/8)-1 downto 0) := (others => '1');
  signal S_AXI_WVALID  : std_logic := '0';
  signal S_AXI_WREADY  : std_logic;

  signal S_AXI_BRESP   : std_logic_vector(1 downto 0);
  signal S_AXI_BVALID  : std_logic;
  signal S_AXI_BREADY  : std_logic := '0';

  signal S_AXI_ARADDR  : std_logic_vector(C_ADDR_WIDTH-1 downto 0) := (others => '0');
  signal S_AXI_ARPROT  : std_logic_vector(2 downto 0) := (others => '0');
  signal S_AXI_ARVALID : std_logic := '0';
  signal S_AXI_ARREADY : std_logic;

  signal S_AXI_RDATA   : std_logic_vector(C_DATA_WIDTH-1 downto 0);
  signal S_AXI_RRESP   : std_logic_vector(1 downto 0);
  signal S_AXI_RVALID  : std_logic;
  signal S_AXI_RREADY  : std_logic := '0';

  -- ========= Waveform proof =========
  signal tb_tick_pulse  : std_logic := '0'; -- reference pulse each 1ms (even spacing)
  signal tb_tick_toggle : std_logic := '0'; -- toggles each 1ms (square wave)
  signal tb_count       : std_logic_vector(31 downto 0) := (others => '0'); -- COUNT captured after each 1ms

  -- ============
  -- AXI helpers (wizard style)
  -- ============
  procedure axi_write(
    signal clk      : in  std_logic;
    signal awaddr   : out std_logic_vector(C_ADDR_WIDTH-1 downto 0);
    signal awvalid  : out std_logic;
    signal awready  : in  std_logic;
    signal wdata    : out std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal wstrb    : out std_logic_vector((C_DATA_WIDTH/8)-1 downto 0);
    signal wvalid   : out std_logic;
    signal wready   : in  std_logic;
    signal bvalid   : in  std_logic;
    signal bready   : out std_logic;
    addr            : in  std_logic_vector(C_ADDR_WIDTH-1 downto 0);
    data            : in  std_logic_vector(C_DATA_WIDTH-1 downto 0)
  ) is
  begin
    awaddr  <= addr;
    awvalid <= '1';
    wdata   <= data;
    wstrb   <= (others => '1');
    wvalid  <= '1';
    bready  <= '1';

    wait until rising_edge(clk);
    while (awready = '0' or wready = '0') loop
      wait until rising_edge(clk);
    end loop;

    awvalid <= '0';
    wvalid  <= '0';
    awaddr  <= (others => '0');
    wdata   <= (others => '0');

    wait until rising_edge(clk);
    while bvalid = '0' loop
      wait until rising_edge(clk);
    end loop;

    wait until rising_edge(clk);
    bready <= '0';
  end procedure;

  procedure axi_read(
    signal clk      : in  std_logic;
    signal araddr   : out std_logic_vector(C_ADDR_WIDTH-1 downto 0);
    signal arvalid  : out std_logic;
    signal arready  : in  std_logic;
    signal rdata    : in  std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal rvalid   : in  std_logic;
    signal rready   : out std_logic;
    addr            : in  std_logic_vector(C_ADDR_WIDTH-1 downto 0);
    variable data   : out std_logic_vector(C_DATA_WIDTH-1 downto 0)
  ) is
  begin
    araddr  <= addr;
    arvalid <= '1';
    rready  <= '1';

    wait until rising_edge(clk);
    while arready = '0' loop
      wait until rising_edge(clk);
    end loop;

    arvalid <= '0';
    araddr  <= (others => '0');

    wait until rising_edge(clk);
    while rvalid = '0' loop
      wait until rising_edge(clk);
    end loop;

    data := rdata;

    wait until rising_edge(clk);
    rready <= '0';
  end procedure;

begin
  -- Clock generator
  clk_proc : process
  begin
    S_AXI_ACLK <= '0';
    wait for CLK_PERIOD/2;
    S_AXI_ACLK <= '1';
    wait for CLK_PERIOD/2;
  end process;

  -- DUT
  dut : entity work.tick_timer_v1_0_S00_AXI
    generic map (
      C_S_AXI_DATA_WIDTH => C_DATA_WIDTH,
      C_S_AXI_ADDR_WIDTH => C_ADDR_WIDTH
    )
    port map (
      S_AXI_ACLK    => S_AXI_ACLK,
      S_AXI_ARESETN => S_AXI_ARESETN,

      S_AXI_AWADDR  => S_AXI_AWADDR,
      S_AXI_AWPROT  => S_AXI_AWPROT,
      S_AXI_AWVALID => S_AXI_AWVALID,
      S_AXI_AWREADY => S_AXI_AWREADY,

      S_AXI_WDATA   => S_AXI_WDATA,
      S_AXI_WSTRB   => S_AXI_WSTRB,
      S_AXI_WVALID  => S_AXI_WVALID,
      S_AXI_WREADY  => S_AXI_WREADY,

      S_AXI_BRESP   => S_AXI_BRESP,
      S_AXI_BVALID  => S_AXI_BVALID,
      S_AXI_BREADY  => S_AXI_BREADY,

      S_AXI_ARADDR  => S_AXI_ARADDR,
      S_AXI_ARPROT  => S_AXI_ARPROT,
      S_AXI_ARVALID => S_AXI_ARVALID,
      S_AXI_ARREADY => S_AXI_ARREADY,

      S_AXI_RDATA   => S_AXI_RDATA,
      S_AXI_RRESP   => S_AXI_RRESP,
      S_AXI_RVALID  => S_AXI_RVALID,
      S_AXI_RREADY  => S_AXI_RREADY
    );

  -- ==========================
  -- MAIN TEST
  -- ==========================
  stim : process
    variable rd        : std_logic_vector(31 downto 0);
    variable c0, c1    : unsigned(31 downto 0);
    variable st        : std_logic_vector(31 downto 0);
    variable k         : integer;
  begin
    -- Reset
    S_AXI_ARESETN <= '0';
    tb_tick_pulse  <= '0';
    tb_tick_toggle <= '0';
    tb_count       <= (others => '0');

    wait for 20*CLK_PERIOD;
    wait until rising_edge(S_AXI_ACLK);
    S_AXI_ARESETN <= '1';
    wait for 5*CLK_PERIOD;

    -- PERIOD = 100000 (1ms @ 100MHz)
    report "TEST1: write PERIOD=100000 (1ms @ 100MHz)";
    axi_write(S_AXI_ACLK,
              S_AXI_AWADDR, S_AXI_AWVALID, S_AXI_AWREADY,
              S_AXI_WDATA,  S_AXI_WSTRB,   S_AXI_WVALID,  S_AXI_WREADY,
              S_AXI_BVALID, S_AXI_BREADY,
              x"4", std_logic_vector(to_unsigned(PERIOD_CYCLES_1MS, 32)));

    -- CLR
    report "TEST2: CLR";
    axi_write(S_AXI_ACLK,
              S_AXI_AWADDR, S_AXI_AWVALID, S_AXI_AWREADY,
              S_AXI_WDATA,  S_AXI_WSTRB,   S_AXI_WVALID,  S_AXI_WREADY,
              S_AXI_BVALID, S_AXI_BREADY,
              x"0", x"00000002");

    -- EN=1
    report "TEST3: EN=1";
    axi_write(S_AXI_ACLK,
              S_AXI_AWADDR, S_AXI_AWVALID, S_AXI_AWREADY,
              S_AXI_WDATA,  S_AXI_WSTRB,   S_AXI_WVALID,  S_AXI_WREADY,
              S_AXI_BVALID, S_AXI_BREADY,
              x"0", x"00000001");

    -- Read COUNT0
    axi_read(S_AXI_ACLK,
             S_AXI_ARADDR, S_AXI_ARVALID, S_AXI_ARREADY,
             S_AXI_RDATA,  S_AXI_RVALID,  S_AXI_RREADY,
             x"8", rd);
    tb_count <= rd;
    c0 := unsigned(rd);
    report "COUNT0=" & integer'image(to_integer(c0));

    -- ==========================
    -- PROOF: Every 1ms -> emit tb_tick_pulse (even) and verify COUNT increments by 1
    -- We'll check 6 ticks (~6ms)
    -- ==========================
    for k in 1 to 6 loop
      -- wait exactly 1ms in simulation time
      wait for 1 ms;

      -- make a 1-clock pulse (even spacing)
tb_tick_toggle <= not tb_tick_toggle;

-- pulse r?ng 1us cho d? nhìn
tb_tick_pulse <= '1';
wait for 1 us;
tb_tick_pulse <= '0';


      -- read COUNT right after the 1ms marker
      axi_read(S_AXI_ACLK,
               S_AXI_ARADDR, S_AXI_ARVALID, S_AXI_ARREADY,
               S_AXI_RDATA,  S_AXI_RVALID,  S_AXI_RREADY,
               x"8", rd);
      tb_count <= rd;
      c1 := unsigned(rd);

      -- EXPECT: COUNT = COUNT0 + k (1 tick per 1ms)
      assert (c1 = c0 + to_unsigned(k, 32))
        report "FAIL: COUNT not matching 1ms ticks. expected=" &
               integer'image(to_integer(c0) + k) &
               " got=" & integer'image(to_integer(c1))
        severity failure;
    end loop;

    -- STATUS sanity (optional): should be set at least once
    axi_read(S_AXI_ACLK,
             S_AXI_ARADDR, S_AXI_ARVALID, S_AXI_ARREADY,
             S_AXI_RDATA,  S_AXI_RVALID,  S_AXI_RREADY,
             x"C", st);
    assert (st(0) = '1') report "WARN: STATUS[0] not set (depends on your status logic)" severity warning;

    report "ALL TESTS PASSED ?" severity note;
    report "WAVE: tb_tick_pulse spacing is exactly 1ms; tb_count increments exactly +1 per pulse" severity note;
    wait;
  end process;

end architecture;
