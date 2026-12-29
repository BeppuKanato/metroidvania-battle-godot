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
	quit()
