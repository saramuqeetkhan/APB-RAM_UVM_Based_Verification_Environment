module apb_ram(
    input pclk,
    input prst,
    input psel,
    input penable,
    input pwrite,
    input [31:0] paddress,
    input [31:0] pwrite_data,
    output reg pready,
    output reg pslv,
    output reg [31:0] pread_data
);

reg [31:0] mem[32];

typedef enum bit [1:0] {idle=0, setup=1, access=2} state_type;

state_type state = idle;

always @(posedge pclk) begin
    if(prst) begin
        pready<=0;
        pslv <=0;
        pread_data <= 32'h0000;
        state<= idle;

        for(int i=0; i<32; i++) begin
            mem[i] <=0;
        end
    end

    else begin


        case(state) 
            idle: begin
                pready<=0;
                pslv <=0;
                pread_data <= 32'h00000000;
                
                if(psel && !penable)
                    state<= setup;
                else
                    state<= idle;
        end

            setup: begin
                if(!psel) 
                    state<=idle;
                else if(psel & penable) begin
                    state<= access;
                    end
            end

            access: begin
                
                if(penable && pwrite) begin                
                    if(paddress<32) begin                     
                        mem[paddress] <= pwrite_data;                       
                        state<= idle;
                    end
                    else begin
                        pslv <= 1;
                        state <= idle;
                    end
                end

                else if(penable && !pwrite) begin
                    if(paddress<32) begin
                        pread_data <= mem[paddress];
                        state<= idle;
                    end
                    else begin
                        pread_data<= 32'hxxxxxxxx;
                        pslv <= 1;
                        state<= idle;
                    end
                end

                else
                    state <= idle;
            end


    default: state<= idle;
    
    
        endcase
   
end
end

assign pready = (state==access) && psel && penable;
endmodule

///////////////////////INTERFACE

interface apb_ram_inf;

    logic pclk;
    logic prst;
    logic psel;
    logic penable;
    logic pwrite;
    logic [31:0] paddress;
    logic [31:0] pwrite_data;
    logic pready;
    logic pslv;
    logic [31:0] pread_data;

endinterface

////////////////////////VERIFICATION ENVIRONMENT

`include "uvm_macros.svh"
import uvm_pkg::*;

typedef enum bit [1:0] { rst_op=0, write_op=1, read_op=2} oper_mode;

////////////////////Transaction Class
class transaction extends uvm_sequence_item;
    `uvm_object_utils(transaction)

    rand oper_mode oper;
    logic prst;
    logic pwrite;
    randc logic [31:0] paddress;
    rand logic [31:0] pwrite_data;
    logic pready;
    logic pslv;
    logic [31:0] pread_data;

    constraint paddr {paddress<= 10;}
    constraint paddr_err {paddress> 31;}

    function new(string name="transaction");
    super.new(name);
    endfunction

endclass

////////////////////////Sequences

class write_seq extends uvm_sequence #(transaction);
    `uvm_object_utils(write_seq)

    transaction t;

    function new(string name= "write_seq");
    super.new(name);
    endfunction

    virtual task body();
    t= transaction::type_id::create("t");
    repeat(11) begin
    
    t.paddr.constraint_mode(1);
    t.paddr_err.constraint_mode(0);
    start_item(t);
    assert(t.randomize);
    t.oper = write_op;
    t.pwrite= 1;
    `uvm_info("Write_seq", $sformatf("operation: %0s, pwrite: %0b, paddress: %0d, pwrite_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pwrite_data), UVM_NONE)
    finish_item(t);
end
    endtask

endclass


class read_seq extends uvm_sequence #(transaction);
    `uvm_object_utils(read_seq)

    transaction t;

    function new(string name= "read_seq");
    super.new(name);
    endfunction

    virtual task body();
    t= transaction::type_id::create("t");
    repeat(11) begin
  
    t.paddr.constraint_mode(1);
    t.paddr_err.constraint_mode(0);
    start_item(t);
    assert(t.randomize);
    t.oper = read_op;
    t.pwrite= 0;
    `uvm_info("Read_seq", $sformatf("operation: %0s, pwrite: %0b, paddress: %0d", t.oper.name(), t.pwrite, t.paddress), UVM_NONE)
    finish_item(t);
end
    endtask

endclass

class write_read_seq extends uvm_sequence #(transaction);
    `uvm_object_utils(write_read_seq)

    transaction t;

    function new(string name= "write_read_seq");
    super.new(name);
    endfunction

    virtual task body();
    repeat(11) begin
    t= transaction::type_id::create("t");
    t.paddr.constraint_mode(1);
    t.paddr_err.constraint_mode(0);

    start_item(t);
    assert(t.randomize);
    t.oper = write_op;
    t.pwrite=1;
    `uvm_info("Write_seq", $sformatf("operation: %0s, pwrite: %0b, paddress: %0d, pwrite_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pwrite_data), UVM_NONE)
    finish_item(t);

    start_item(t);
    assert(t.randomize);
    t.oper = read_op;
    t.pwrite= 0;
    `uvm_info("Read_seq", $sformatf("operation: %0s, pwrite: %0b, paddress: %0d", t.oper.name(), t.pwrite, t.paddress), UVM_NONE)
    finish_item(t);
end
    endtask

endclass

class write_error_seq extends uvm_sequence #(transaction);
    `uvm_object_utils(write_error_seq)

    transaction t;

    function new(string name= "write_error_seq");
    super.new(name);
    endfunction

    virtual task body();
    repeat(5) begin
    t= transaction::type_id::create("t");
    t.paddr.constraint_mode(0);
    t.paddr_err.constraint_mode(1);
    start_item(t);
    assert(t.randomize);
    t.oper = write_op;
    t.pwrite= 1;
    `uvm_info("Write_seq", $sformatf("operation: %0s, pwrite: %0b, paddress: %0d, pwrite_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pwrite_data), UVM_LOW)
    finish_item(t);
end
    endtask

endclass


class read_error_seq extends uvm_sequence #(transaction);
    `uvm_object_utils(read_error_seq)

    transaction t;

    function new(string name= "read_error_seq");
    super.new(name);
    endfunction

    virtual task body();
    repeat(5) begin
    t= transaction::type_id::create("t");
    t.paddr.constraint_mode(0);
    t.paddr_err.constraint_mode(1);
    start_item(t);
    assert(t.randomize);
    t.oper = read_op;
    t.pwrite= 0;
    `uvm_info("Read_seq", $sformatf("operation: %0s, write_bit: %0b, address: %0d, read_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pread_data), UVM_LOW)
    finish_item(t);
end
    endtask

endclass

class reset extends uvm_sequence #(transaction);
    `uvm_object_utils(reset)

    transaction t;

    function new(string name= "reset");
    super.new(name);
    endfunction

    virtual task body();
    repeat(5) begin
    t= transaction::type_id::create("t");
    t.paddr.constraint_mode(0);
    t.paddr_err.constraint_mode(1);
    start_item(t);
    assert(t.randomize);
    t.oper = rst_op;
    t.prst = 1;
    `uvm_info("Reset_seq", "Reset Sequence", UVM_NONE)
    finish_item(t);
end
    endtask

endclass


/////////////////////Driver

class driver extends uvm_driver #(transaction);
    `uvm_component_utils(driver)

    transaction t;
    virtual apb_ram_inf vif;

    function new(string name="driver", uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
            
        t=transaction::type_id::create("t");
    if(!uvm_config_db#(virtual apb_ram_inf)::get(this, "", "vif", vif))
    `uvm_error("DRV", "Error accessing Interface");
    
    endfunction
    
    task reset_op();
    repeat(1) begin
        @(posedge vif.pclk);
        vif.prst<=1;
        vif.psel <= 0;
        vif.penable <= 0;
        vif.paddress <= 'h0;
        vif.pwrite_data <= 'h0;
        `uvm_info("DRV", "System Reset: Start of simulation", UVM_NONE)
        end
    endtask


    task drive();
        reset_op();

        forever begin


            seq_item_port.get_next_item(t);

        if(t.oper==rst_op) begin
            @(posedge vif.pclk);
            vif.prst <= t.prst;
            vif.psel <= 0;
            vif.penable <= 0;
            vif.paddress <= 'h0;
            vif.pwrite_data <= 'h0;
            `uvm_info("DRV", "System reset", UVM_NONE)
        end

        else if(t.oper==write_op)begin
            @(posedge vif.pclk);
            vif.prst<=0;
            vif.psel<=1;
            vif.paddress <= t.paddress;
            vif.pwrite_data <= t.pwrite_data;
            vif.pwrite<= t.pwrite;

            @(posedge vif.pclk);
            vif.penable <= 1;

            `uvm_info("DRV", $sformatf("operation: %0s, write_bit: %0b, address: %0d, write_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pwrite_data), UVM_NONE)

            @(negedge vif.pready);
            vif.penable <=0;
            t.pslv <= vif.pslv;
        end

        else if(t.oper==read_op)begin
            @(posedge vif.pclk);
            vif.prst<=0;
            vif.psel<=1;
            vif.paddress <= t.paddress;
            vif.pwrite<= t.pwrite;

            @(posedge vif.pclk);
            vif.penable <= 1;

            `uvm_info("DRV", $sformatf("operation: %0s, write_bit: %0b, address: %0d", t.oper.name(), t.pwrite, t.paddress), UVM_NONE)

            @(negedge vif.pready);
            vif.penable <=0;
            t.pread_data <= vif.pread_data; 
            t.pslv <= vif.pslv;   
        end

        seq_item_port.item_done();

    end
    endtask

    virtual task run_phase(uvm_phase phase);
        drive();
    endtask

endclass

//////////////////////Monitor

class monitor extends uvm_monitor;
    `uvm_component_utils(monitor)

    transaction t;
    virtual apb_ram_inf vif;
    uvm_analysis_port#(transaction) send;

    function new(string name="monitor", uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    send= new("send", this);
    if(!uvm_config_db#(virtual apb_ram_inf)::get(this,"", "vif", vif))
    `uvm_error("MON", "Error accessing interface");
    endfunction

    virtual task run_phase(uvm_phase phase);

    forever begin
        t= transaction::type_id::create("t");
        @(posedge vif.pclk);
        
        if(vif.prst)begin
            t.oper = rst_op;
            `uvm_info("MON", "System reset", UVM_NONE)
            send.write(t);
        end
        else if(vif.psel && vif.penable && vif.pready) begin 
            if(vif.pwrite) begin
            t.oper = write_op;
            t.pwrite = vif.pwrite;
            t.pwrite_data = vif.pwrite_data;
            t.paddress = vif.paddress;
            t.pslv = vif.pslv;
            `uvm_info("MON", $sformatf("operation: %0s, write_bit: %0b, address: %0d, write_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pwrite_data), UVM_NONE)
            send.write(t);
        end

        else if(!vif.pwrite) begin
            @(negedge vif.pready); 
            t.oper = read_op;
            t.pwrite = vif.pwrite;
            t.pread_data = vif.pread_data;
            t.paddress = vif.paddress;
            t.pslv = vif.pslv;
            `uvm_info("MON", $sformatf("operation: %0s, writebit: %0b, address: %0d, read_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pread_data), UVM_NONE)
            send.write(t);
        end
        end

        
    end
    endtask
endclass


//////////////////////////////Scoreboard

class scoreboard extends uvm_scoreboard;
    `uvm_component_utils(scoreboard)

    uvm_analysis_imp#(transaction, scoreboard) rec;

    reg [31:0] temp_mem[32]= '{default:0};

    function new(string name ="scoreboard", uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    rec= new("rec", this);
    endfunction

    virtual function void write(transaction t);

    if(t.oper ==rst_op) begin
        `uvm_info("SCO", "System reset successful", UVM_NONE)
    end

    else if(t.oper== write_op)begin
        if(t.pslv) begin
             `uvm_info("SCO", "SLV Error during write_op", UVM_NONE)
        end
        else begin
        temp_mem[t.paddress]= t.pwrite_data;
        `uvm_info("SCO", $sformatf("operation: %0s, writebit: %0b, address: %0d, write_data: %0d, temp_mem_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pwrite_data, temp_mem[t.paddress]), UVM_NONE)
        end
    end

    else if(t.oper== read_op) begin
        if(t.pslv) begin
             `uvm_info("SCO", "SLV Error during read_op", UVM_NONE)
        end

        else begin
            if(temp_mem[t.paddress]== t.pread_data) begin
            `uvm_info("SCO", $sformatf("operation: %0s, writebit: %0b, address: %0d, read_data: %0d, temp_mem_data: %0d", t.oper.name(), t.pwrite, t.paddress, t.pread_data, temp_mem[t.paddress]), UVM_NONE)
            `uvm_info("SCO", "Test Passed", UVM_NONE)
            end
            else
            `uvm_info("SCO", "Test failed", UVM_NONE)
        end
    end
$display("------------------------------------------------------------------");
    endfunction

endclass

/////////////////////////////Agent

class agent extends uvm_agent;
    `uvm_component_utils(agent)

    driver drv;
    monitor mon;
    uvm_sequencer#(transaction) seqr;

    function new(string name="agent", uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    drv= driver::type_id::create("drv", this);
    mon= monitor::type_id::create("mon", this);
    seqr= uvm_sequencer#(transaction)::type_id::create("seqr", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    drv.seq_item_port.connect(seqr.seq_item_export);
    endfunction

endclass

/////////////////////////////Environment

class environment extends uvm_env;
    `uvm_component_utils(environment)

    agent agt;
    scoreboard sco;

    function new(string name="environment", uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agt= agent::type_id::create("agt", this);
    sco= scoreboard::type_id::create("sco", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agt.mon.send.connect(sco.rec);
    endfunction
endclass

////////////////////////////////Test

class test extends uvm_test;
    `uvm_component_utils(test)

    write_seq wr_seq;
    read_seq rd_seq;
    write_read_seq wr_rd_seq;
    write_error_seq wr_err_seq;
    read_error_seq rd_err_seq;
    reset rst_seq;


    environment env;

    function new(string name="test", uvm_component parent);
        super.new(name, parent);
    endfunction


    virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env= environment::type_id::create("env", this);
    wr_seq= write_seq::type_id::create("wr_seq");
    rd_seq= read_seq::type_id::create("rd_seq");
    wr_rd_seq= write_read_seq::type_id::create("wr_rd_seq");
    wr_err_seq= write_error_seq::type_id::create("wr_err_seq");
    rd_err_seq= read_error_seq::type_id::create("rd_err_seq");
    rst_seq= reset::type_id::create("rst_seq");
    endfunction

    virtual task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    
    wr_seq.start(env.agt.seqr);
    #50;
    rd_seq.start(env.agt.seqr);
    #50;

    phase.drop_objection(this);
    endtask
endclass

////////////////////////////Test Bench

module tb;
    apb_ram_inf inf();
    apb_ram dut (.pclk(inf.pclk), .prst(inf.prst), .psel(inf.psel), .penable(inf.penable), .pwrite(inf.pwrite), .paddress(inf.paddress), .pwrite_data(inf.pwrite_data),
    .pready(inf.pready), .pslv(inf.pslv), .pread_data(inf.pread_data));


    initial begin
        inf.pclk =0;
end

always #10 inf.pclk <= ~inf.pclk;

initial begin
    uvm_config_db#(virtual apb_ram_inf)::set(null, "*", "vif", inf);
    run_test("test");
end

initial begin
    $dumpfile("dump.vcd");
    $dumpvars;
    end

endmodule