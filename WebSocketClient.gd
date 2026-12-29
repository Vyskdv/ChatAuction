class_name WebSocketClient extends Node

@onready var chat_channel_name = ""
@onready var URL_INPUT = %StreamURLInput
@onready var CONNECT_BUTTON = %SubmitAcct


var wsClient = WebSocketPeer.new()

var display_name_regex = RegEx
var name_color_regex = RegEx
var text_parse_regex = RegEx

var sub_parse_regex = RegEx

var parse_regex_base : String

var connected = false
var bid_command = "!bid "

var chat_nickname : String
var message_queue = []

var HOST = "wss://irc-ws.chat.twitch.tv:443"
var ping_message = "PING"

signal connected_to_chat()
signal bid_parsed(bid, bidder, name_color)

func _init() -> void:
	display_name_regex = RegEx.create_from_string("display-name=[^;]*")
	name_color_regex = RegEx.create_from_string("color=[^;]*")
	sub_parse_regex = RegEx.create_from_string("subscriber=[^;]*")
	chat_nickname = "justinfan" + str(randi() % 100000)
	connected = false
	
func _ready() -> void:
	CONNECT_BUTTON.pressed.connect(connect_to_channel)
	
func connect_to_channel():
	chat_channel_name = URL_INPUT.get_text()
	wsClient.connect_to_url(HOST)
	
	message_queue.push_back("CAP REQ :twitch.tv/tags twitch.tv/commands")
	message_queue.push_back("NICK " + chat_nickname)
	
	parse_regex_base = "tmi.twitch.tv PRIVMSG #" + chat_channel_name + " :"
	text_parse_regex = RegEx.create_from_string(parse_regex_base + ".*")
	
	message_queue.push_back("JOIN #" + chat_channel_name)
	
func _process(_delta):
	wsClient.poll()
	var state = wsClient.get_ready_state()
	if (state == WebSocketPeer.STATE_OPEN):
		if (!connected):
			connected = true
			connected_to_chat.emit()
		#We only do things IF the state is open.
		while wsClient.get_available_packet_count():
			var packet = wsClient.get_packet()
			
			if wsClient.was_string_packet():
				var packet_text = packet.get_string_from_utf8()
				var ping = is_ping(packet_text)
				
				if (ping):
					#We should address pings ASAP.
					message_queue.push_front(ping)
				else:
					check_for_words(packet_text)
			else:
				print("< Got binary data from server: %d bytes" % packet.size())
				
		#Send messages 
		if (!message_queue.is_empty()):
			wsClient.send_text(message_queue.pop_front())
			
	elif state == WebSocketPeer.STATE_CLOSED:
		if (!connected):
			return
		# `WebSocketPeer.STATE_CLOSED` means the connection has fully closed.
		# It is now safe to stop polling.
		# The code will be `-1` if the disconnection was not properly notified by the remote peer.
		var code = wsClient.get_close_code()
		print("WebSocket closed with code: %d. Clean: %s" % [code, code != -1])
		set_process(false) # Stop processing.

func is_ping(message : String):
	if (message.begins_with(ping_message)):
		var pong_message = "PONG" + message.erase(0, ping_message.length())
		return pong_message
	return false

func check_for_words(packet_text):
	var parsed_dict = parse_irc_string_to_dict(packet_text)
	#print("Parsed dict: ", parsed_dict)
	
	if (parsed_dict == null or parsed_dict.is_empty() or !parsed_dict.has("text")):
		return
	
	if (!parsed_dict.get("text").begins_with(bid_command)):
		return
	
	var bid_amt = parsed_dict.get("text").trim_prefix(bid_command)
	
	if(bid_amt.is_valid_int()):
		bid_parsed.emit(bid_amt, parsed_dict.get("name"), parsed_dict.get("color"))
	else:
		var bid_amt_substr = bid_amt.substr(0, bid_amt.length() - 2)
		if(bid_amt_substr.is_valid_int() and
		bid_amt_substr.to_int() == bid_amt.to_int()):
			bid_parsed.emit(bid_amt_substr, parsed_dict.get("name"), parsed_dict.get("color"))
		
func parse_irc_string_to_dict(irc_message : String):
	if (irc_message == null or
	irc_message.is_empty() or 
	!irc_message.contains(parse_regex_base)):
		return {}
		
	var str_text = text_parse_regex.search(irc_message)
	
	#print(irc_message)
	
	if (str_text == null):
		#You NEED the text, or nothing works.
		return {}
		
	var irc_vals = {}
	str_text = str_text.strings[0].trim_prefix(parse_regex_base).strip_edges().strip_escapes().to_lower()
	irc_vals.get_or_add("text", str_text)
	
	
	var display_name = display_name_regex.search(irc_message)
	var name_color = name_color_regex.search(irc_message)
	var is_sub = sub_parse_regex.search(irc_message) 
	
	if (is_sub != null):
		is_sub = is_sub.strings[0]
		var split_vals = is_sub.split("=")
		if (split_vals[1] != "1"):
			return {}
	else:
		return {}
	
	if (display_name != null):
		display_name = display_name.strings[0]
		var split_vals = display_name.split("=")
		
		if (split_vals.size() != 2 or 
		split_vals[1] == " :" or 
		split_vals[1].is_empty()):
			return {}
			
		irc_vals.get_or_add("name",split_vals[1])
		
	if (name_color != null):
		name_color = name_color.strings[0]
		var split_vals = name_color.split("=")
			
		if (split_vals.size() != 2 or 
		split_vals[1] == " :" or 
		split_vals[1].is_empty()):
			split_vals[1] = "#000000"
			
		irc_vals.get_or_add("color",split_vals[1])
	
	return irc_vals

func _exit_tree() -> void:
	#Disconnect if the client leaves the scene. This should only happen if you quit.
	wsClient.close()
