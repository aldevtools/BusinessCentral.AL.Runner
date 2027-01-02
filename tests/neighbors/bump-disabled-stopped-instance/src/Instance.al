// A test before the stop reads what an earlier codeunit left in a single instance, and writes a row when it is set.
// bump-disabled-stopped-instance-default holds the same code for the default order.
// SI E: the earlier codeunit stopped. SI F: it passed. SI G: nothing earlier names the instance.
// In the strict order SI E runs first, so SI F and SI G also run after a stopped codeunit.
table 50200 "SI Stopped" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50201 "SI Passed" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50202 "SI Fresh" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }

codeunit 50200 "SI Held Stopped"
{
    SingleInstance = true;
    var Given: Boolean;
    procedure Put() begin Given := true; end;
    procedure Has(): Boolean begin exit(Given); end;
}
codeunit 50201 "SI Held Passed"
{
    SingleInstance = true;
    var Given: Boolean;
    procedure Put() begin Given := true; end;
    procedure Has(): Boolean begin exit(Given); end;
}
codeunit 50202 "SI Held Fresh"
{
    SingleInstance = true;
    var Given: Boolean;
    procedure Put() begin Given := true; end;
    procedure Has(): Boolean begin exit(Given); end;
}

codeunit 50210 "SI F Gives"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Gives() var H: Codeunit "SI Held Passed"; begin H.Put(); end;
}
codeunit 50211 "SI F Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First() var H: Codeunit "SI Held Passed"; W: Record "SI Passed"; begin if H.Has() then begin W.K := 'A'; W.Insert(); end; end;
    [Test] procedure Second() begin GlobalLanguage(-5); end;
}
codeunit 50212 "SI F Reader"
{
    Subtype = Test;
    [Test] procedure AfterAGivenInstance() var W: Record "SI Passed"; begin if not W.IsEmpty() then Error('rows'); end;
}
codeunit 50213 "SI G Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First() var H: Codeunit "SI Held Fresh"; W: Record "SI Fresh"; begin if H.Has() then begin W.K := 'A'; W.Insert(); end; end;
    [Test] procedure Second() begin GlobalLanguage(-5); end;
}
codeunit 50214 "SI G Reader"
{
    Subtype = Test;
    [Test] procedure AfterAFreshInstance() var W: Record "SI Fresh"; begin if not W.IsEmpty() then Error('rows'); end;
}
codeunit 50215 "SI E Gives"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Gives() var H: Codeunit "SI Held Stopped"; begin GlobalLanguage(-5); H.Put(); end;
}
codeunit 50216 "SI E Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First() var H: Codeunit "SI Held Stopped"; W: Record "SI Stopped"; begin if H.Has() then begin W.K := 'A'; W.Insert(); end; end;
    [Test] procedure Second() begin GlobalLanguage(-5); end;
}
codeunit 50217 "SI E Reader"
{
    Subtype = Test;
    [Test] procedure AfterAStoppedInstance() var W: Record "SI Stopped"; begin if not W.IsEmpty() then Error('rows'); end;
}
