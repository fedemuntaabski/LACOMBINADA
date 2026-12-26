extends TestCase

const CENTER := Vector2(1280, 720)


func test_grenade_explodes_on_arrival() -> void:
	var enemies: Array[Enemy] = []
	var zombie := SlowZombie.new(CENTER)
	add_child(zombie)
	var grenade := Grenade.new(CENTER - Vector2(300, 0), CENTER, 50.0, 1000.0, 100.0)
	var explosions := []
	grenade.exploded.connect(func(center: Vector2, _radius: float) -> void: explosions.append(center))
	for i in 600:
		grenade.step(FRAME)
		if not grenade.active:
			grenade.finish(enemies)
			break
	check_equal(explosions.size(), 1, "explosiones")
	check(explosions[0].distance_to(CENTER) < 20.0, "explota donde estaba el objetivo")


func test_grenade_damages_the_group() -> void:
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons = [GrenadeLauncher.new()]
	var enemies: Array[Enemy] = []
	for i in 3:
		var zombie := SlowZombie.new(CENTER + Vector2(60, i * 30.0))
		zombie.max_health = 9999.0
		zombie.health = 9999.0
		add_child(zombie)
		enemies.append(zombie)
	for i in 120:
		manager.step(FRAME, CENTER, enemies)
	for zombie in enemies:
		check(zombie.health < zombie.max_health, "la explosión alcanza a todos")


func test_machine_gun_beats_the_pistol() -> void:
	var gun := LightMachineGun.new()
	var pistol := Pistol.new()
	check(gun.damage < pistol.damage, "pega menos por bala")
	check(gun.damage / gun.fire_delay > pistol.damage / pistol.fire_delay, "pega más por segundo")


func test_sniper_pierces_each_enemy_once() -> void:
	var enemies: Array[Enemy] = []
	for i in GameConfig.SNIPER_PENETRATION + 2:
		var zombie := SlowZombie.new(CENTER + Vector2(80 + i * 60.0, -30))
		zombie.max_health = 99999.0
		zombie.health = 99999.0
		add_child(zombie)
		enemies.append(zombie)
	var target := Vector2(CENTER.x + 1000.0, enemies[0].position.y)
	var shot := SniperShot.new(Vector2(CENTER.x, target.y), target, 10.0, 1000.0, GameConfig.SNIPER_PENETRATION)
	for i in 200:
		shot.step(1.0 / 240.0)
		if shot.active:
			shot.check_hits(enemies)
	var damaged := enemies.filter(func(enemy: Enemy) -> bool: return enemy.health < enemy.max_health)
	check_equal(damaged.size(), GameConfig.SNIPER_PENETRATION, "enemigos atravesados")
	for enemy: Enemy in damaged:
		check_near(enemy.health, 99989.0, 0.01, "un solo impacto por enemigo")


func test_shotgun_fires_every_pellet() -> void:
	var enemies: Array[Enemy] = [SlowZombie.new(CENTER)]
	add_child(enemies[0])
	var shots := Shotgun.new().step(FRAME, CENTER - Vector2(50, 0), enemies)
	check_equal(shots.size(), GameConfig.SHOTGUN_PROJECTILE_COUNT, "perdigones")


func test_no_more_than_the_maximum_weapons() -> void:
	var manager := WeaponManager.new()
	add_child(manager)
	for type: Weapon.Type in Weapon.Type.values():
		manager.add_weapon(type)
	check_equal(manager.weapons.size(), GameConfig.MAX_WEAPONS, "armas")
	check(not manager.add_weapon(Weapon.Type.PISTOL), "no se repite un arma")


func test_descriptions_match_the_balance() -> void:
	check(str(GameConfig.SHOTGUN_PROJECTILE_COUNT) in Weapon.DESCRIPTIONS[Weapon.Type.SHOTGUN], "perdigones")
	check(str(GameConfig.SNIPER_PENETRATION) in Weapon.DESCRIPTIONS[Weapon.Type.SNIPER_RAILGUN], "penetración")


func test_every_upgrade_does_what_its_card_says() -> void:
	for type: Weapon.Type in Weapon.Type.values():
		var player := create_player(CENTER)
		var manager := WeaponManager.new()
		add_child(manager)
		manager.weapons = [Weapon.create(type)]
		for option in UpgradeManager._weapon_options(manager.weapons[0]):
			var weapon := manager.weapons[0]
			var before := _stat(weapon, option.type)
			var level := weapon.level
			check(UpgradeManager.apply(option, player, manager), "se aplica " + option.title)
			check_equal(weapon.level, level + 1, "nivel después de " + option.title)
			var after := _stat(weapon, option.type)
			var number := option.description.to_int()
			var gain := roundi((after / before - 1.0) * 100.0) if "%" in option.description else roundi(after - before)
			check_equal(gain, number, option.title)


func _stat(weapon: Weapon, type: UpgradeOption.Type) -> float:
	match type:
		UpgradeOption.Type.WEAPON_DAMAGE:
			return weapon.damage
		UpgradeOption.Type.WEAPON_FIRE_RATE:
			return 1.0 / weapon.fire_delay
		UpgradeOption.Type.WEAPON_IMPACT_AREA:
			return weapon.attack_range if weapon is Flamethrower else weapon.impact_area
		UpgradeOption.Type.WEAPON_CONE_ANGLE:
			return weapon.cone_angle
		_:
			return weapon.target_count
