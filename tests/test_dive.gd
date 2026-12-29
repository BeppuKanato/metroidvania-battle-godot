extends SceneTree
## 穴へ飛び込む場面。最後まで進むか、「とばす」で同じ場所に着地するか。
func _initialize() -> void:
	var ends: Array[Vector3] = []
	for skip: bool in [false, true]:
		var d := DiveTrial.new()
		root.add_child(d)
		var frames := 0
		while d._cards == null or d._cards.landed < 1.0:
			await process_frame
			frames += 1
			if skip and d.clock > DiveTrial.DARK + 0.5 and d._cards.landed == 0.0:
				var press := InputEventAction.new()
				press.action = "ui_accept"
				press.pressed = true
				Input.parse_input_event(press)
			assert(frames < 1500)
		ends.append(d._dolls[DiveTrial.MINE].position)
		print("%s: %.1f秒で着地後1秒、場所 %s" % ["とばす" if skip else "そのまま", frames / 60.0, ends[-1]])
		d.queue_free()
		await process_frame
	print("飛び込む場面 " + ("すべてOK" if ends[0].distance_to(ends[1]) < 0.01 else "場所がちがう"))
	quit()
