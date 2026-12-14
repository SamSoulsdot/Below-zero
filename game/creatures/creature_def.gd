class_name CreatureDef
extends RefCounted
## Definizione dati di una creatura (TECHNICAL_DESIGN §12.2; GDD §5.11-5.12).
##
## Contratto di leggibilità (P-41): telegraph >= 0,5 s, debolezza dichiarata
## (luce diretta), via di fuga (corsa del giocatore 5,0 celle/s > chase 4,0),
## nessuno scontro obbligatorio. Tutti i valori sono `provvisorio (prototipo M2)`.

## Identificatore tecnico del prototipo (nessun nome narrativo).
const AMBUSHER_ID: StringName = &"ambusher_prototype"

var id: StringName = &""
## Ruolo narrativo: non definito, slot narrativi N-xx non assegnati.
var narrative_role: StringName = &""
## Debolezza dichiarata (P-41).
var weakness: StringName = &"light"
## Solo identificatore: l'audio non esiste in M2.
var audio_signature_id: StringName = &""

## Il rumore è percepito entro hearing_radius_cells * loudness.
var hearing_radius_cells: float = 10.0
var sight_radius_cells: float = 8.0

var speed_patrol: float = 0.0
var speed_chase: float = 4.0
var retreat_speed: float = 4.5

var alert_duration: float = 0.5
var telegraph_duration: float = 0.7
var attack_range_cells: float = 1.0
var attack_damage: int = 20
var attack_cooldown: float = 2.0

## Intensità 0..1 oltre la quale la creatura è «illuminata».
var light_threshold: float = 0.5
## Esposizione continua alla luce prima di ritirarsi.
var light_retreat_time: float = 0.4

var lose_interest_distance_cells: float = 14.0
var search_time: float = 6.0

# --- Presenza (PROWL): la creatura dormiente ronda a distanza, fuori dalla luce ---------
## Tutti i valori di questa sezione e delle seguenti sono `provvisorio (ciclo 3)`: da tarare
## in scena. Il giocatore fermo e silenzioso resta sempre al sicuro: da PROWL non si colpisce
## mai (serve ALERT -> CHASE -> TELEGRAPH).
## Intensità luminosa (0..1) oltre la quale una creatura in ronda è «illuminata» e si ritira:
## più bassa di `light_threshold`, perché alla distanza di osservazione basta il bordo del cono.
var prowl_light_threshold: float = 0.1
## Il tempo di attesa si accumula solo con il giocatore entro questa distanza (celle).
var prowl_trigger_cells: float = 40.0
## La ronda parte solo entro questa distanza (celle, Chebyshev): la mappa di distanze copre
## una finestra di 64 celle centrata sul giocatore.
var prowl_start_reach_cells: float = 30.0
## Sotto questa distanza (celle) dal giocatore la ronda non parte (sarebbe già un allarme).
var prowl_start_min_cells: float = 12.0
## Intervallo (s di gioco) tra due ronde: ogni volta un valore deterministico (hash).
var prowl_interval_min: float = 40.0
var prowl_interval_max: float = 110.0
## Distanza (celle) a cui la creatura si ferma e osserva: oltre il raggio della lampada (10).
var prowl_standoff_min_cells: float = 14.0
var prowl_standoff_max_cells: float = 18.0
## Se il giocatore si allontana oltre standoff + margine, la creatura lo segue a distanza.
var prowl_trail_slack_cells: float = 3.0
## Passo lento di avvicinamento (celle/s): inferiore alla camminata del giocatore (3,0).
var prowl_speed: float = 2.5
## Tempo di permanenza al punto di osservazione prima di ritirarsi (s).
var prowl_dwell_min: float = 6.0
var prowl_dwell_max: float = 12.0
## Durata massima di una ronda (s), avvicinamento compreso.
var prowl_max_total: float = 45.0
## Senza via verso il giocatore per questo tempo (s) la ronda si interrompe.
var prowl_no_path_abort: float = 2.5
## Intervalli (s) tra due segnali sonori direzionali (raschio o respiro), irregolari.
var prowl_cue_first_min: float = 1.5
var prowl_cue_first_max: float = 3.0
var prowl_cue_interval_min: float = 2.5
var prowl_cue_interval_max: float = 6.0
## Escalation PROWL -> ALERT: il giocatore si avvicina a meno di questa distanza (celle)...
var prowl_alert_distance_cells: float = 8.0
## ... fa rumore forte (>= prowl_loud_noise) entro prowl_noise_radius_cells...
var prowl_loud_noise: float = 0.75
var prowl_noise_radius_cells: float = 12.0
## ... oppure ha la lampada al minimo con la creatura in linea di vista entro questa distanza.
var prowl_lamp_low_radius_cells: float = 14.0
## Attorno alla stazione (base) nessuna creatura ronda né attacca: zona sicura (GDD §5.16).
var station_safe_radius_cells: float = 14.0

# --- Minaccia multilivello (ThreatManager) ----------------------------------------------
## Ritardo (s) con cui una creatura segue dal pozzo: deterministico (hash), 3,5-6,5 s.
var follower_delay_min: float = 3.5
var follower_delay_max: float = 6.5
## Primo segnale d'avvertimento (s dopo l'arrivo del giocatore) e intervallo tra i segnali,
## che si accorcia man mano che il seguace si avvicina.
var follower_warn_first: float = 0.8
var follower_cue_interval_start: float = 1.6
var follower_cue_interval_end: float = 0.7
## Distanza massima (celle) dal pozzo per seguire (CHASE/TELEGRAPH); ALERT/SEARCH entro la
## seconda soglia.
var follower_trigger_cells: float = 24.0
var follower_soft_trigger_cells: float = 14.0
var follower_cooldown: float = 20.0
## Preavviso extra (s) all'arrivo dal pozzo, oltre `alert_duration`.
var follower_arrival_grace: float = 1.0
## Se il giocatore è fermo entro questa distanza (celle) dal pozzo l'arrivo attende, al più
## `follower_hold_max` s (i segnali continuano).
var follower_player_clear_cells: float = 3.0
var follower_hold_max: float = 4.0
## Tempo (s) oltre il quale una creatura attiva su un livello lasciato torna alla tana.
var freeze_settle_time: float = 4.0
## Nessuna creatura attiva a meno di questa distanza (celle) dal punto di arrivo.
var freeze_safe_distance_cells: float = 12.0


## Creatura d'imboscata del prototipo M2 (valori provvisori).
static func ambusher() -> CreatureDef:
	var def: CreatureDef = CreatureDef.new()
	def.id = AMBUSHER_ID
	def.audio_signature_id = &"ambusher.hiss"
	return def
