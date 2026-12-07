class_name FeelConfig
extends Resource
## Semua parameter "rasa" (GDD Bagian 6.2). Nilainya diatur di res://config/feel.tres.

@export_group("Gerak")
@export var move_speed: float = 70.0            ## px/s
@export var acceleration: float = 520.0         ## px/s²
@export var deceleration: float = 700.0         ## px/s²
@export var air_control: float = 0.8            ## pengali akselerasi saat di udara
@export var jump_velocity: float = -170.0       ## px/s
@export var gravity: float = 520.0              ## px/s²
@export var fall_gravity_mult: float = 1.15     ## jatuh sedikit lebih berat, terasa mantap
@export var jump_cut_mult: float = 0.55         ## lepas tombol lebih awal = lompatan lebih rendah
@export var max_fall_speed: float = 260.0

@export_group("Toleransi input")
@export var input_buffer_time: float = 0.12     ## 120 ms
@export var coyote_time: float = 0.10           ## 100 ms

@export_group("Squash & stretch")
@export var squash_on_land: Vector2 = Vector2(1.25, 0.78)
@export var squash_return_time: float = 0.12
@export var stretch_on_jump: Vector2 = Vector2(0.85, 1.18)
@export var stretch_return_time: float = 0.18

@export_group("Hidup")
@export var bob_amplitude: float = 1.0          ## px
@export var bob_freq_per_speed: float = 0.06    ## Hz per px/s (70 px/s ≈ 4 pantulan/detik)
@export var breath_scale: float = 0.03          ## 1.0 ↔ 1.03
@export var breath_period: float = 2.4          ## detik
@export var idle_look_after: float = 6.0
@export var idle_sit_after: float = 15.0
@export var trail_lifetime: float = 0.6

@export_group("Kamera")
@export var camera_smoothing: float = 4.0
@export var camera_lookahead: float = 18.0      ## px ke arah gerak
@export var camera_lookahead_speed: float = 2.5
@export var focus_zoom: float = 1.15
@export var focus_time: float = 1.2
