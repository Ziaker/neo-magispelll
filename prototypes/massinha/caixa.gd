class_name Caixa


## Caixa de quinas redondas com malha fina, para o relevo e a bolinha.
static func faz(m: Vector3, r: float, passo: float, malhas: Dictionary) -> ArrayMesh:
	var chave := "%s %s %s" % [m, r, passo]
	if malhas.has(chave):
		return malhas[chave]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	for eixo in 3:
		for s in [-1.0, 1.0]:
			var u := (eixo + 1) % 3
			var w := (eixo + 2) % 3
			var nu := clampi(ceili(m[u] * 2.0 / passo), 6, 150)
			var nw := clampi(ceili(m[w] * 2.0 / passo), 6, 150)
			var base := v.size()
			for i in nu + 1:
				for j in nw + 1:
					var q := Vector3.ZERO
					q[eixo] = m[eixo] * s
					q[u] = _passo(float(i) / nu, m[u], r)
					q[w] = _passo(float(j) / nw, m[w], r)
					var dentro := q.clamp(-m + Vector3.ONE * r, m - Vector3.ONE * r)
					var d := (q - dentro).normalized()
					v.append(dentro + d * r)
					n.append(d)
			for i in nu:
				for j in nw:
					var a := base + i * (nw + 1) + j
					var b := a + nw + 1
					ix.append_array([a, b + 1, b, a, a + 1, b + 1] if s > 0.0 else [a, b, b + 1, a, b + 1, a + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malhas[chave] = mesh
	return mesh


## Mais pontos perto da quina, onde a curva esta.
static func _passo(f: float, m: float, r: float) -> float:
	var x := f * 2.0 - 1.0
	return lerpf(x, sin(x * PI * .5), clampf(r / m, .15, .6)) * m
