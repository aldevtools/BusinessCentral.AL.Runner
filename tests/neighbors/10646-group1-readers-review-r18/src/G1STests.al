// Each reader takes rows of a table with a group 1 set and does not ask the set. Expected everywhere: the rows main reads. Alone is
// main's answer; After and Before have the call main refuses in the same test, so they have no answer. A session per codeunit.

codeunit 97970 "G1S FlowCount Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-count', '', '5'); end; }
codeunit 97971 "G1S FlowCount After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'flow-count', '', '5'); end; }
codeunit 97972 "G1S FlowCount Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-count', 'count', '5'); end; }

codeunit 97973 "G1S FlowExist Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-exist', '', 'true'); end; }
codeunit 97974 "G1S FlowExist After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'flow-exist', '', 'true'); end; }
codeunit 97975 "G1S FlowExist Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-exist', 'count', 'true'); end; }

codeunit 97976 "G1S FlowLookup Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-lookup', '', 'Name1'); end; }
codeunit 97977 "G1S FlowLookup After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'flow-lookup', '', 'Name1'); end; }
codeunit 97978 "G1S FlowLookup Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-lookup', 'count', 'Name1'); end; }

codeunit 97979 "G1S FlowAuto Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-auto', '', '5'); end; }
codeunit 97980 "G1S FlowAuto After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'flow-auto', '', '5'); end; }
codeunit 97981 "G1S FlowAuto Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-auto', 'count', '5'); end; }

codeunit 97982 "G1S FlowFilter Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-filter', '', '1'); end; }
codeunit 97983 "G1S FlowFilter After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'flow-filter', '', '1'); end; }
codeunit 97984 "G1S FlowFilter Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'flow-filter', 'count', '1'); end; }

codeunit 97985 "G1S Relation Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'relation', '', 'R1'); end; }
codeunit 97986 "G1S Relation After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'relation', '', 'R1'); end; }
codeunit 97987 "G1S Relation Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'relation', 'count', 'R1'); end; }

codeunit 97988 "G1S Caption Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'caption', '', 'Hosts - Name1'); end; }
codeunit 97989 "G1S Caption After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'caption', '', 'Hosts - Name1'); end; }
codeunit 97990 "G1S Caption Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'caption', 'count', 'Hosts - Name1'); end; }

codeunit 97991 "G1S Entry Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'entry', '', 'R1'); end; }
codeunit 97992 "G1S Entry After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'entry', '', 'R1'); end; }
codeunit 97993 "G1S Entry Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'entry', 'count', 'R1'); end; }

codeunit 97994 "G1S Query Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'query', '', '12345'); end; }
codeunit 97995 "G1S Query After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count', 'query', '', '12345'); end; }
codeunit 97996 "G1S Query Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'query', 'count', '12345'); end; }

// A report asks a set that a cell covers, so its set here is the Time. A page that opens over any set is refused on main and here.
codeunit 97997 "G1S Report Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('late', 'report', '', '12345'); end; }
codeunit 97998 "G1S Report After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count,late', 'report', '', '12345'); end; }
codeunit 97999 "G1S Report Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('late', 'report', 'flag,count', '12345'); end; }

codeunit 98000 "G1S Page Alone" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('late', 'page', '', '12345'); end; }
codeunit 98001 "G1S Page After" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag,count,late', 'page', '', '12345'); end; }
codeunit 98002 "G1S Page Before" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('late', 'page', 'flag,count', '12345'); end; }

// The same two over the set on Flag, which main reads past. Expected: the rows of the set.
codeunit 98003 "G1S Report Set" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'report', 'count', '24'); end; }
codeunit 98004 "G1S Page Set" { Subtype = Test; [Test] procedure T() var S: Codeunit "G1S State"; begin S.Reads('flag', 'page', 'count', '24'); end; }
