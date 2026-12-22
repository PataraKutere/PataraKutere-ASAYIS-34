extends RefCounted
## Closed, arc-length sampled lane with quadratic corner transitions.
var points: PackedVector3Array = []
var distances: PackedFloat32Array = []
var length := 0.0

func build(corners: Array, radius: float = 4.5) -> void:
	points.clear()
	distances.clear()
	length = 0
	for i in range(corners.size()):
		var p: Vector3 = corners[i]
		var prev: Vector3 = corners[posmod(i-1,corners.size())]
		var next: Vector3 = corners[(i+1)%corners.size()]
		var a: Vector3 = p+(prev-p).normalized()*radius
		var b: Vector3 = p+(next-p).normalized()*radius
		for j in range(9):
			var t := float(j)/8.0
			points.append(a.lerp(p,t).lerp(p.lerp(b,t),t))
	for i in range(points.size()):
		distances.append(length)
		length += points[i].distance_to(points[(i+1)%points.size()])

func sample(distance: float) -> Vector3:
	var d := fposmod(distance,length)
	var lo := 0
	var hi := points.size()-1
	while lo<hi:
		var mid := (lo+hi+1)/2
		if distances[mid]<=d: lo=mid
		else: hi=mid-1
	var end: float = distances[lo+1] if lo+1<points.size() else length
	return points[lo].lerp(points[(lo+1)%points.size()],(d-distances[lo])/maxf(end-distances[lo],0.001))

func pose(distance: float) -> Transform3D:
	var p := sample(distance)
	var f := (sample(distance+0.6)-sample(distance-0.6)).normalized()
	return Transform3D(Basis.looking_at(f,Vector3.UP),p)

func nearest_distance(p: Vector3) -> float:
	var best := INF
	var result := 0.0
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i+1)%points.size()]
		var edge := b-a
		var t := clampf((p-a).dot(edge)/maxf(edge.length_squared(),0.0001),0,1)
		var diff := p.distance_squared_to(a+edge*t)
		if diff<best:
			best=diff
			result=distances[i]+edge.length()*t
	return result
