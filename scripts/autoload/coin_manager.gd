extends Node

## Centralized Coin Manager for Little Bloom.
## Manages player coin balance, handles additions/deductions,
## and ensures the balance never drops below zero.

## Emitted whenever the coin balance changes.
## [param new_balance] is the updated total, [param change] is the delta.
signal coins_changed(new_balance: int, change: int)

## Emitted specifically when coins are added.
signal coins_added(amount: int, new_balance: int)

## Emitted specifically when coins are spent or deducted.
signal coins_spent(amount: int, new_balance: int)

const INITIAL_COINS: int = 0

var _coins: int = 0

## Property alias for direct reading/access: CoinManager.coins
var coins: int:
	get:
		return _coins
	set(value):
		set_coins(value)


func _ready() -> void:
	reset(INITIAL_COINS)


## Resets coins to an initial balance (defaults to INITIAL_COINS).
func reset(initial_amount: int = INITIAL_COINS) -> void:
	var prev := _coins
	_coins = maxi(0, initial_amount)
	coins_changed.emit(_coins, _coins - prev)


## Returns the current coin balance.
func get_coins() -> int:
	return _coins


## Adds coins to player's balance.
## Amount must be strictly greater than 0.
## Returns the new coin balance.
func add_coins(amount: int) -> int:
	if amount <= 0:
		return _coins

	_coins += amount
	coins_added.emit(amount, _coins)
	coins_changed.emit(_coins, amount)
	return _coins


## Checks if player has at least [param amount] coins.
func can_afford(amount: int) -> bool:
	if amount <= 0:
		return true
	return _coins >= amount


## Deducts coins from balance.
## Ensures balance can NEVER become negative.
## Returns true if successful, false if insufficient coins or invalid amount.
func remove_coins(amount: int) -> bool:
	if amount <= 0:
		return false

	if _coins < amount:
		return false

	_coins -= amount
	coins_spent.emit(amount, _coins)
	coins_changed.emit(_coins, -amount)
	return true


## Alias for remove_coins, convenient for shop transactions or area unlocking.
func spend_coins(amount: int) -> bool:
	return remove_coins(amount)


## Direct setter with negative protection clamp.
func set_coins(amount: int) -> void:
	var target := maxi(0, amount)
	if target == _coins:
		return
	var diff := target - _coins
	_coins = target
	coins_changed.emit(_coins, diff)
