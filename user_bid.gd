class_name UserBid extends PanelContainer

@onready var user_label =  %User
@onready var bid_label =  %Bid
@onready var CLEAR_BUTTON = %ClearButton

var current_value = -1
var current_bidder = ""

func _ready() -> void:
	CLEAR_BUTTON.pressed.connect(clear_display)

func get_current_value():
	return current_value
	
func get_current_bidder():
	return current_bidder
	
func set_display_values(bid, bidder, name_color):
	var user_name = "[color=" + name_color + "]" + bidder + "[/color]"
	user_label.set_text(user_name)
	bid_label.set_text(bid)
	set_current_value(bid)
	set_current_bidder(bidder)
	show()
	
func set_current_value(new_value):
	current_value = new_value.to_int()
	
func set_current_bidder(new_value):
	current_bidder = new_value

func clear_display():
	user_label.set_text("")
	bid_label.set_text("")
	set_current_value("-1")
	set_current_bidder("")
