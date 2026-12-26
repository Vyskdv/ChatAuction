class_name Bids extends GridContainer

var bid_display = preload("res://user_bid.tscn")

@onready var CHAT_READER = %ChatReader
@onready var CLEAR_BUTTON = %Clear
@onready var STARTSTOP_BUTTON = %Start_End

var BID_NODES = []

var top_bids = 10
var max_bid_index = top_bids - 1

var start_auction = false

func _ready() -> void:
	start_auction = false
	for i in range(top_bids + 1):
		var new_bid = bid_display.instantiate()
		new_bid.show()
		BID_NODES.append(new_bid)
		add_child(new_bid)
		
	CHAT_READER.bid_parsed.connect(set_bid)
	STARTSTOP_BUTTON.pressed.connect(start_bids)
	CLEAR_BUTTON.pressed.connect(clear_bids)
	
func set_bid(bid, bidder, name_color):
	if (!start_auction):
		return
	
	var replace_pos = get_display_position(bid.to_int(), bidder)

	if (replace_pos != -1):
		if (remove_duplicate_bidder(bidder, bid.to_int()) == -1):
			return
		
		BID_NODES[top_bids].set_display_values(bid, bidder, name_color)
		move_child(BID_NODES[top_bids], replace_pos)
		
		BID_NODES = get_children()
		
		BID_NODES[top_bids].clear_display()
		BID_NODES[top_bids].hide()
		
func get_display_position(new_val, bidder):
	for pos in top_bids:
		if(BID_NODES[pos].get_current_value() == new_val and 
		BID_NODES[pos].get_current_bidder() == bidder):
			return -1
			
		if (BID_NODES[pos].get_current_value() < new_val or
		BID_NODES[pos].get_current_value() == -1):
			return pos
	
	return -1
	
func remove_duplicate_bidder(bidder, current_bid):
	for pos in top_bids:
		if (BID_NODES[pos].get_current_bidder() == bidder):
			if (BID_NODES[pos].get_current_value() > current_bid):
				return -1
				
			BID_NODES[pos].clear_display()
			
	for pos in max_bid_index:
		if (BID_NODES[pos].get_current_value() == -1):
			move_child(BID_NODES[pos], top_bids)
			
	return 1
	
func clear_bids():
	for bid_node in BID_NODES:
		bid_node.clear_display()
		
	start_auction = false
	STARTSTOP_BUTTON.set_text(STARTSTOP_BUTTON.START_TEXT)
		
func start_bids():
	start_auction = !start_auction
