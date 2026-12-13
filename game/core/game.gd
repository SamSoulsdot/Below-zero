extends Node
## Macchina a stati globale (TECHNICAL_DESIGN §2.2).
##
## In M0 contiene solo lo stato di avvio; scambio di scene, salvataggio e
## orchestrazione arriveranno con i prototipi successivi.

signal state_changed(old_state: State, new_state: State)

enum State { BOOT, MENU, EXPEDITION }

var state: State = State.BOOT


## Cambia lo stato globale ed emette `state_changed` solo se lo stato è diverso.
func change_state(new_state: State) -> void:
	if new_state == state:
		return
	var old_state: State = state
	state = new_state
	state_changed.emit(old_state, new_state)
