extends SceneTree
## 帰って換金する場面。最後まで進むか、積み上がった数と結果の合計が合うか。
func _initialize() -> void:
	var d := ReturnTrial.new()
	root.add_child(d)
	await process_frame
	var frames := 0
	while d.clock < ReturnTrial.END and frames < 1400:
		await process_frame
		frames += 1
	var coins := 0
	for one in d._coins:
		coins += int(one.visible) * 10
	var good := d.clock >= ReturnTrial.END and ReturnTrial.paid(ReturnTrial.RESULT) == ReturnTrial.total() and coins == ReturnTrial.total()
	print("合計 %d、数字 %d、金貨 %d枚分" % [ReturnTrial.total(), ReturnTrial.paid(ReturnTrial.RESULT), coins])
	print("換金の場面 " + ("すべてOK" if good else "合わない"))
	d.queue_free()
	await process_frame
	var fast := ReturnTrial.new() # 押しっぱなしなら、早く終わる
	root.add_child(fast)
	await process_frame
	Input.action_press(&"ui_accept")
	var short := 0
	while fast.clock < ReturnTrial.END and short < 1400:
		await process_frame
		short += 1
	Input.action_release(&"ui_accept")
	await process_frame
	print("ふつう %.1f秒、押しっぱなし %.1f秒。離すと等速 %s" % [frames / 60.0, short / 60.0, Engine.time_scale == 1.0])
	quit()
