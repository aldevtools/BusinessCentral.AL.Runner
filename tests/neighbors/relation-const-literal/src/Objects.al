enum 50100 "CL Kind"
{
    value(0; Blank) { }
    value(1; "(A)") { }
    value(2; "A|B") { }
    value(3; "A&B") { }
    value(4; "A..B") { }
    value(5; "<A") { }
    value(6; ">A") { }
    value(7; "=A") { }
    value(8; "<>A") { }
    value(9; "A*") { }
    value(10; "A?") { }
    value(11; "@a") { }
    value(12; "A'B") { }
    value(13; " A") { }
    value(14; "A ") { }
    value(15; A) { }
    value(16; B) { }
}

table 50100 "CL Class"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Opt; Option) { OptionMembers = Blank,"(A)","A|B","A&B","A..B","<A",">A","=A","<>A","A*","A?","@a","A'B"," A","A ",A,B; }
        field(3; Enm; Enum "CL Kind") { }
        field(4; Cd; Code[10]) { }
        field(5; Tx; Text[10]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50101 "CL User"
{
    fields
    {
        field(1; PK; Integer) { }
        field(11; O1; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("(A)")); }
        field(31; E1; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("(A)")); }
        field(51; C1; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('(A)')); }
        field(71; T1; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('(A)')); }
        field(12; O2; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("A|B")); }
        field(32; E2; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("A|B")); }
        field(52; C2; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A|B')); }
        field(72; T2; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A|B')); }
        field(13; O3; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("A&B")); }
        field(33; E3; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("A&B")); }
        field(53; C3; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A&B')); }
        field(73; T3; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A&B')); }
        field(14; O4; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("A..B")); }
        field(34; E4; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("A..B")); }
        field(54; C4; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A..B')); }
        field(74; T4; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A..B')); }
        field(15; O5; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("<A")); }
        field(35; E5; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("<A")); }
        field(55; C5; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('<A')); }
        field(75; T5; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('<A')); }
        field(16; O6; Code[10]) { TableRelation = "CL Class".Code where(Opt = const(">A")); }
        field(36; E6; Code[10]) { TableRelation = "CL Class".Code where(Enm = const(">A")); }
        field(56; C6; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('>A')); }
        field(76; T6; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('>A')); }
        field(17; O7; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("=A")); }
        field(37; E7; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("=A")); }
        field(57; C7; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('=A')); }
        field(77; T7; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('=A')); }
        field(18; O8; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("<>A")); }
        field(38; E8; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("<>A")); }
        field(58; C8; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('<>A')); }
        field(78; T8; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('<>A')); }
        field(19; O9; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("A*")); }
        field(39; E9; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("A*")); }
        field(59; C9; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A*')); }
        field(79; T9; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A*')); }
        field(20; O10; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("A?")); }
        field(40; E10; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("A?")); }
        field(60; C10; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A?')); }
        field(80; T10; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A?')); }
        field(21; O11; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("@a")); }
        field(41; E11; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("@a")); }
        field(61; C11; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('@a')); }
        field(81; T11; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('@a')); }
        field(22; O12; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("A'B")); }
        field(42; E12; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("A'B")); }
        field(62; C12; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A''B')); }
        field(82; T12; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A''B')); }
        field(23; O13; Code[10]) { TableRelation = "CL Class".Code where(Opt = const(" A")); }
        field(43; E13; Code[10]) { TableRelation = "CL Class".Code where(Enm = const(" A")); }
        field(63; C13; Code[10]) { TableRelation = "CL Class".Code where(Cd = const(' A')); }
        field(83; T13; Code[10]) { TableRelation = "CL Class".Code where(Tx = const(' A')); }
        field(24; O14; Code[10]) { TableRelation = "CL Class".Code where(Opt = const("A ")); }
        field(44; E14; Code[10]) { TableRelation = "CL Class".Code where(Enm = const("A ")); }
        field(64; C14; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A ')); }
        field(84; T14; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A ')); }
        field(25; O15; Code[10]) { TableRelation = "CL Class".Code where(Opt = const(A)); }
        field(45; E15; Code[10]) { TableRelation = "CL Class".Code where(Enm = const(A)); }
        field(65; C15; Code[10]) { TableRelation = "CL Class".Code where(Cd = const('A')); }
        field(85; T15; Code[10]) { TableRelation = "CL Class".Code where(Tx = const('A')); }
        field(91; F1; Code[10]) { TableRelation = "CL Class".Code where(Opt = filter("A|B")); }
        field(92; F2; Code[10]) { TableRelation = "CL Class".Code where(Opt = filter("(A)")); }
        field(93; F3; Code[10]) { TableRelation = "CL Class".Code where(Opt = filter('(A)')); }
        field(94; F4; Code[10]) { TableRelation = "CL Class".Code where(Opt = filter('A|B')); }
        field(95; F5; Code[10]) { TableRelation = "CL Class".Code where(Cd = filter('A|B')); }
        field(96; F6; Code[10]) { TableRelation = "CL Class".Code where(Enm = filter("(A)")); }
        field(101; N1; Integer) { FieldClass = FlowField; CalcFormula = count("CL Class" where(Opt = const("A|B"))); }
        field(102; N2; Integer) { FieldClass = FlowField; CalcFormula = count("CL Class" where(Cd = const('A|B'))); }
        field(103; N3; Integer) { FieldClass = FlowField; CalcFormula = count("CL Class" where(Opt = filter("A|B"))); }
        field(104; N4; Integer) { FieldClass = FlowField; CalcFormula = count("CL Class" where(Opt = filter('A|B'))); }
        field(105; N5; Integer) { FieldClass = FlowField; CalcFormula = count("CL Class" where(Enm = const("(A)"))); }
    }
    keys { key(PK; PK) { Clustered = true; } }
}
