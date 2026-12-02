extends RefCounted
class_name WeldingModel

# Educational SMAW model. Values are heuristics for gameplay, not a welding
# procedure specification or a validated metallurgical/thermal solver.

static func evaluate_smaw(current_a: float, travel_speed_mm_s: float, work_angle_deg: float, arc_length_mm: float) -> Dictionary:
	var current_score := clampf(100.0 - absf(current_a - 80.0) * 2.2, 0.0, 100.0)
	var speed_score := clampf(100.0 - absf(travel_speed_mm_s - 4.0) * 13.0, 0.0, 100.0)
	var angle_score := clampf(100.0 - absf(work_angle_deg - 70.0) * 1.8, 0.0, 100.0)
	var arc_score := clampf(100.0 - absf(arc_length_mm - 3.0) * 17.0, 0.0, 100.0)
	var score := roundi(current_score * 0.30 + speed_score * 0.28 + angle_score * 0.20 + arc_score * 0.22)

	var issue := "Parâmetros equilibrados. Observe o perfil e mantenha a mesma técnica."
	if current_a < 70.0:
		issue = "Corrente baixa: risco didático de cordão frio e falta de fusão."
	elif current_a > 92.0:
		issue = "Corrente elevada: risco de mordedura, excesso de calor e perfuração."
	elif travel_speed_mm_s > 5.8:
		issue = "Avanço rápido: pode gerar cordão estreito e fusão insuficiente."
	elif travel_speed_mm_s < 2.4:
		issue = "Avanço lento: pode gerar reforço excessivo e aporte térmico elevado."
	elif work_angle_deg < 60.0 or work_angle_deg > 80.0:
		issue = "Ângulo fora da faixa de treino: pode deslocar o metal e assimetrizar o cordão."
	elif arc_length_mm > 4.2:
		issue = "Arco longo: tende a aumentar instabilidade e respingos."
	elif arc_length_mm < 2.0:
		issue = "Arco muito curto: aumenta o risco de grudar o eletrodo."

	var grade := "Precisa melhorar"
	if score >= 90:
		grade = "Excelente"
	elif score >= 78:
		grade = "Bom"
	elif score >= 62:
		grade = "Em desenvolvimento"

	return {
		"score": score,
		"grade": grade,
		"issue": issue,
		"current_score": roundi(current_score),
		"speed_score": roundi(speed_score),
		"angle_score": roundi(angle_score),
		"arc_score": roundi(arc_score)
	}
