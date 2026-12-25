class_name StreamSelectorContainer extends PanelContainer

@onready var CHAT_READER = %ChatReader
@onready var AUCTION = %BidContainer

func _ready() -> void:
	CHAT_READER.connected_to_chat.connect(chatroom_connected)
	
func chatroom_connected():
	hide()
	AUCTION.show()
