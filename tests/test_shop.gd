extends SceneTree
## 道具屋。22個全部を、エラーなしで使って見せられるか。買うとお金が減って、2回は買えないか。
func _initialize() -> void:
	var d := ShopTrial.new()
	root.add_child(d)
	await process_frame
	d._hands = true
	while d.clock < ShopTrial.ARRIVE + 0.2:
		await process_frame
	var quiet: Array[String] = []
	for i in Shops.WARES.size():
		d.pick(i)
		d._shake = 9.0
		var hit := false
		for f in 170:
			await process_frame
			hit = hit or d._shake < 0.02
		if not hit:
			quiet.append(Shops.WARES[i])
	d.pick(5)
	var first := d.buy()
	var again := d.buy()
	var good := first and not again and d.money == 470 - ShopTrial.PRICE and quiet == ["wall", "shield", "wind"] and ShopTrial.TEXT.size() == Shops.WARES.size()
	print("かかしに当たらない物: %s、残り %d" % [quiet, d.money])
	print("道具屋 " + ("すべてOK" if good else "合わない"))
	quit()
