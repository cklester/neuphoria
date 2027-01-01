# Records

A **record** says which parts a value has, and the type of each:

```euphoria
record person
    string name
    integer age = 0
end record

person ann = person(name => "Ann", age => 31)
ann.age += 1
puts(1, $"{ann.name} is {ann.age}\n")     -- Ann is 32
```

The parts are called **fields**. Records are declared outside of routines.

## Making one

`person(...)` makes a record. Name the fields, in any order. Those with a default value can be left out, and if all of them have one, `person()` is enough.

If a variable has the same name as a field, the variable alone will do:

```euphoria
record rock
    atom x, y, spin
end record

function new_rock(atom x, atom y)
    return rock(x, y, spin => 0)      -- short for rock(x => x, y => y, spin => 0)
end function
```

It goes by the name and not by the place, so `rock(y, x, spin => 0)` makes the same rock. A value without a name, as in `rock(5, y, spin => 0)`, is an error.

One variable and nothing else, as in `rock(x)`, asks whether `x` is a rock, as with every type. For a record with one field, write `rock(x => x)`.

## Using one

A record is a type, for variables, parameters, and the fields of other records:

```euphoria
record point
    atom x = 0, y = 0
end record

record ship
    string name = "ship"
    point pos = point()
end record

ship s = ship()
s.pos.x += 5
```

- A name that is not a field is found before the program runs: `a person has no field agee. It has: name, age`.
- A value of the wrong type stops the program: `type_check failure, ann.age is "x"`.
- `ship t = s` makes `t` a ship of its own. Changing `t.name` does not change `s`.
- A routine that changes a ship has to return it: `s = move(s)`.

## Lists of records

Write **sequence of** and the name of a record, for a list that holds only those:

```euphoria
sequence of person staff = {}

staff = append(staff, person(name => "Ann"))
staff[1].age = 31
staff[1].agee = 31            -- an error, before the program runs
staff = append(staff, 5)      -- stops the program

for p in staff do
    puts(1, p.name & "\n")    -- p is known to be a person
end for
```

It works for variables, parameters and fields, and is a sequence like any other. A record can have a list of its own kind, as in a family tree:

```euphoria
record member
    string name
    sequence of member children = {}
end record
```

Only the name of a record can follow `of`. For other lists, use `sequence`.

A function does not say what it returns. So in `staff_of(x)[1].agee` the wrong name is only found when the program gets there. Put the result in a `sequence of person` first.

## A record is a map

The names of the fields are the keys of a [map][maps], so all that works with a map works with a record:

```euphoria
? ann["age"]                  -- the same as ann.age
for key => value in ann do
    ? {key, value}
end for
```

It does not matter where a map comes from, or what else is in it. This one is a `person` too:

```euphoria
person bob = {"name" => "Bob", "age" => 27, "shoe size" => 44}
```

### The dot

`m.width` is short for `m["width"]`, for any map. There is one difference: with a dot you cannot add a key. `m.widht = 5` stops the program
with `key "widht" is not in the map`, and `m["widht"] = 5` adds it.

A function in a field has to be taken out before you call it:

```euphoria
routine on_click = b.on_click
on_click(b)
```

## Speed

A field is read or changed about as fast as an element of a sequence. Making or copying a record takes two to four times as long as a sequence of the same size.

When you append a record to a `sequence of`, only that one is checked. When you give it a plain `sequence`, each element is, and so at each call
with a plain `sequence` for such a parameter.

[maps]: values.md#maps
