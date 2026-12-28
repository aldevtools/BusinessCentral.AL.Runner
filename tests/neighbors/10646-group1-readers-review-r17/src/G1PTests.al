// The set of a table lives as long as the session of a test codeunit, so each test has a codeunit of its own. Every test reads:
// what stands before the export, what the trigger does on the first row it sees, what on the second, the XmlPort, the rows seen.

// The set stays while the pass runs: its rows.
codeunit 97970 "G1P Xml Stays" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', '', '', 97960, '24'); end; }
codeunit 97971 "G1P Text Stays" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', '', '', 97961, '24'); end; }
codeunit 97972 "G1P Fixed Stays" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', '', '', 97962, '24'); end; }
codeunit 97973 "G1P Xml Stays Modify" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'modify', '', 97960, '24'); end; }
codeunit 97974 "G1P Xml Same Again" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'hold-flag', '', 97960, '24'); end; }
codeunit 97975 "G1P Xml Other Table" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'other-table', '', 97960, '24'); end; }

// A variable that does not hold the set changes it: main refuses the change. Expected: the rows of the new set.
codeunit 97976 "G1P Xml Other" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'other-noflag', '', 97960, '235'); end; }
codeunit 97977 "G1P Xml Other Modify" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'other-noflag,modify', '', 97960, '235'); end; }
codeunit 97978 "G1P Xml Modify Then Other" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'modify', 'other-noflag', 97960, '245'); end; }
codeunit 97979 "G1P Xml Other And Back" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'other-noflag,other-flag', '', 97960, '24'); end; }
codeunit 97980 "G1P Text Other" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'other-noflag', '', 97961, '235'); end; }
codeunit 97981 "G1P Fixed Other" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'other-noflag', '', 97962, '235'); end; }
codeunit 97982 "G1P Once Other Back" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'other-unflag', '', 97963, '2'); end; }
codeunit 97983 "G1P Xml Subscriber" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; S: Codeunit "G1P State"; begin S.WhenModified('other-noflag'); H.Rows('hold-flag', 'modify', '', 97960, '235'); end; }

// Main runs the change, over rows it reads without the set. Expected: the rows of the new set, which main does not give.
codeunit 97984 "G1P Xml Holder" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'hold-noflag', '', 97960, '235'); end; }
codeunit 97985 "G1P Text Holder" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'hold-noflag', '', 97961, '235'); end; }
codeunit 97986 "G1P Xml Holder And Back" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'hold-noflag,hold-flag', '', 97960, '24'); end; }
codeunit 97987 "G1P Xml Other Untag" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-tag', 'other-untag', '', 97960, '2345'); end; }
codeunit 97988 "G1P Xml Inner" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag', 'inner', '', 97960, '235'); end; }

// No set stands when the pass begins: main runs the change and its rows stay. Expected: main's rows.
codeunit 97989 "G1P Xml First" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', 'hold-flag', '', 97960, '12345'); end; }
codeunit 97990 "G1P Text First" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', 'hold-flag', '', 97961, '12345'); end; }
codeunit 97991 "G1P Xml First Pre Item" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', '', '', 97964, '12345'); end; }
codeunit 97992 "G1P Xml First After Back" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag,hold-none', 'hold-flag', '', 97960, '12345'); end; }
codeunit 97993 "G1P Xml Stale Holder Back" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag,copy,hold-none', 'copy-tag', '', 97960, '12345'); end; }

// The same, where main refuses a call before or in the pass. Expected: the rows of the new set.
codeunit 97994 "G1P Xml First Then Other" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', 'other-flag', 'other-noflag', 97960, '123'); end; }
codeunit 97995 "G1P Xml First After Take" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag,other-unflag', 'other-flag', '', 97960, '124'); end; }
codeunit 97996 "G1P Xml First After Count" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag,other-count,hold-none', 'hold-flag', '', 97960, '124'); end; }
codeunit 97997 "G1P Text First After Count" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag,other-count,hold-none', 'hold-flag', '', 97961, '124'); end; }
// The call main refuses comes after the first set in the pass: in the same trigger, in a later row, after the export.
codeunit 98007 "G1P Xml Count In Trigger" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', 'hold-flag,other-count', '', 97960, '124'); end; }
codeunit 98008 "G1P Text Count In Trigger" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', 'hold-flag,other-count', '', 97961, '124'); end; }
codeunit 98009 "G1P Xml Count In Later Row" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', 'hold-flag', 'other-count', 97960, '124'); end; }
codeunit 98010 "G1P Text Count In Later Row" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('', 'hold-flag', 'other-count', 97961, '124'); end; }
codeunit 98011 "G1P Xml Count After" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.RowsThen('', 'hold-flag', 'other-count', 97960, '124'); end; }
codeunit 98012 "G1P Text Count After" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.RowsThen('', 'hold-flag', 'other-count', 97961, '124'); end; }

// The call main refuses is one of an earlier test; the second test makes none. Expected of the second: main's rows.
codeunit 98013 "G1P Xml Earlier Test" { Subtype = Test;
    [Test] procedure T1() var H: Codeunit "G1P Run"; begin H.Earlier('hold-flag,other-count'); end;
    [Test] procedure T2() var H: Codeunit "G1P Run"; begin H.RowsTwice(97960, '12345'); end; }
codeunit 98014 "G1P Text Earlier Test" { Subtype = Test;
    [Test] procedure T1() var H: Codeunit "G1P Run"; begin H.Earlier('hold-flag,other-count'); end;
    [Test] procedure T2() var H: Codeunit "G1P Run"; begin H.RowsTwice(97961, '12345'); end; }

// The set does not change in the pass, but has a form no cell has (a Time), so the pass keeps main's rows. No row is in the set.
// Alone, and with a call main refuses before and after the export.
codeunit 98015 "G1P Xml Late" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-late', '', '', 97960, '12345'); end; }
codeunit 98016 "G1P Xml Late After Count" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag,other-count,hold-late', '', '', 97960, ''); end; }
codeunit 98017 "G1P Text Late After Count" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-flag,other-count,hold-late', '', '', 97961, ''); end; }
codeunit 98018 "G1P Xml Late Then Count" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.RowsThen('hold-late', '', 'hold-nolate,hold-flag,other-count', 97960, ''); end; }

// The export of an earlier test or of OnRun kept main's rows and its text stays in a global; a later test makes only the call
// main refuses and asserts on the text. No row is in the set of the export.
codeunit 98019 "G1P Kept From Test" { Subtype = Test;
    var S: Codeunit "G1P State";
    [Test] procedure T1() var H: Codeunit "G1P Run"; begin H.Rows('hold-late', '', '', 97960, '12345'); end;
    [Test] procedure T2() var None: Record "G1P Row"; begin S.Acts('hold-nolate,hold-flag,other-count', None); S.Saw(''); end; }
codeunit 98020 "G1P Kept From OnRun" { Subtype = Test;
    var S: Codeunit "G1P State";
    trigger OnRun() var H: Codeunit "G1P Run"; begin H.Rows('hold-late', '', '', 97960, '12345'); end;
    [Test] procedure T() var None: Record "G1P Row"; begin S.Acts('hold-nolate,hold-flag,other-count', None); S.Saw(''); end; }

// The other way round: OnRun makes the call main refuses, the test only the export.
codeunit 98021 "G1P Count In OnRun" { Subtype = Test;
    trigger OnRun() var H: Codeunit "G1P Run"; begin H.Earlier('hold-flag,other-count,hold-none'); end;
    [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-late', '', '', 97960, ''); end; }

// Main runs all of this: the take-back of one Integer filter, then the set of a variable that got its record by assignment.
codeunit 97998 "G1P Xml Stale Other Back" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.Rows('hold-tag,copy,other-untag', 'copy-tag', '', 97960, '12345'); end; }

// Two exports of one instance, the second over a set in a form that no cell has. Expected: main's rows of the second.
codeunit 97999 "G1P Xml Again" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainXml('', false, '12345'); end; }
codeunit 98000 "G1P Text Again" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainText('', false, '12345'); end; }
codeunit 98001 "G1P Xml Again Break" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainXml('stop', false, '12345'); end; }
codeunit 98002 "G1P Text Again Break" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainText('stop', false, '12345'); end; }
codeunit 98003 "G1P Xml Again Error" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainXml('fail', false, '12345'); end; }
codeunit 98004 "G1P Text Again Error" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainText('fail', false, '12345'); end; }
// The instance got a view with an old group 1 filter: the second export reads with that filter again.
codeunit 98005 "G1P Xml Again Own" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainXml('', true, '24'); end; }
codeunit 98006 "G1P Text Again Own" { Subtype = Test; [Test] procedure T() var H: Codeunit "G1P Run"; begin H.AgainText('', true, '24'); end; }
