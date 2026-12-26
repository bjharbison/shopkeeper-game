class_name SkillMix
extends RefCounted

## Which kind of order each serving turn is (docs/specs/M3-2.md), until M3-9 plans
## whole sessions. Pure. Even turns and the last turn are plain "find"; odd turns
## take the other skills in the order given, round and round, starting at
## `offset`. So no skill but "find" is ever asked twice running.
##   block(10, ["find", "count"]) = f c f c f c f c f f


static func block(turns: int, skills: PackedStringArray, offset: int = 0) -> PackedStringArray:
	var others := PackedStringArray()
	for s in skills:
		if s != "find":
			others.append(s)
	var out := PackedStringArray()
	var k := 0
	for i in maxi(0, turns):
		if others.is_empty() or i % 2 == 0 or i == turns - 1:
			out.append("find")
		else:
			out.append(others[posmod(offset + k, others.size())])
			k += 1
	return out
