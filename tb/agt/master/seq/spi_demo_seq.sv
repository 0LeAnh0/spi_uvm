//***************************************************************************************************************
// Author: Van Le
// vanleatwork@yahoo.com
// Phone: VN: 0396221156, US: 5125841843
//***************************************************************************************************************
class spi_demo_seq #(type REQ = uvm_sequence_item, type RSP = uvm_sequence_item) extends base_seq #(REQ,RSP);

  `uvm_object_param_utils(spi_demo_seq #(REQ,RSP))
  
  string my_name;
  int unsigned loop_count = 4;
   
  function new(string name="");
    super.new(name);
		my_name = name;
  endfunction

  function bit [127:0] get_miso_payload(int unsigned iter_idx);
    bit [31:0] loop_mask;

    loop_mask = iter_idx;
    get_miso_payload = {
      32'hdddddddd ^ loop_mask,
      32'hcccccccc ^ loop_mask,
      32'hbbbbbbbb ^ loop_mask,
      32'haaaaaaaa ^ loop_mask
    };
  endfunction

  task body;
    REQ req_pkt;
    RSP rsp_pkt; 

	 super.body();
          
    for (int ii=0; ii<loop_count; ii++) begin
      spi_cfg_h.sem.get(1);
      req_pkt = REQ::type_id::create($psprintf("req_pkt_id_%d",ii));
      req_pkt.miso = get_miso_payload(ii);
      wait_for_grant();
      send_request(req_pkt);
      uvm_report_info(my_name,$psprintf("Sending packet "));
      get_response(rsp_pkt);
      uvm_report_info(my_name,$psprintf("Received reponse packet %x",rsp_pkt.addr));
    end
  endtask
   
endclass
