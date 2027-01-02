// What a later codeunit may read after a codeunit that stopped or was not run as a whole, one table per shape.
// GlobalLanguage(-5) stops a test or an OnRun trigger in al-runner. The codeunits with TestPermissions = Disabled run first.

table 50200 "SK Given" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50201 "SK Written" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50202 "SK Given Refused" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50203 "SK Written Refused" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50204 "SK Parent" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50205 "SK Child"
{
    fields { field(1; K; Code[20]) { } field(2; Parent; Code[20]) { TableRelation = "SK Parent"; } }
    keys { key(PK; K) { } }
}
table 50206 "SK Parent Tests" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50207 "SK Child Tests"
{
    fields { field(1; K; Code[20]) { } field(2; Parent; Code[20]) { TableRelation = "SK Parent Tests"; } }
    keys { key(PK; K) { } }
}
table 50208 "SK Quiet" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }

// A test that ran to its end before the stop, from a table that is not known.
codeunit 50204 "SK B Writes Unknown"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Gives() var T: Record "SK Given"; begin GlobalLanguage(-5); T.K := 'A'; T.Insert(); end;
}
codeunit 50205 "SK B Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First() var T: Record "SK Given"; W: Record "SK Written"; begin if not T.IsEmpty() then begin W.K := 'A'; W.Insert(); end; end;
    [Test] procedure Second() begin GlobalLanguage(-5); end;
}
codeunit 50206 "SK B Reader"
{
    Subtype = Test;
    [Test] procedure WrittenAfterAnUnknownRead() var W: Record "SK Written"; begin if not W.IsEmpty() then Error('rows'); end;
}

// The same, from a table that a codeunit with a refused OnRun trigger filled.
codeunit 50207 "SK C Refused OnRun"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    trigger OnRun() begin GlobalLanguage(-5); end;
    [Test] procedure Gives() var T: Record "SK Given Refused"; begin T.K := 'A'; T.Insert(); end;
}
codeunit 50208 "SK C Stops"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure First() var T: Record "SK Given Refused"; W: Record "SK Written Refused"; begin if T.IsEmpty() then begin W.K := 'A'; W.Insert(); end; end;
    [Test] procedure Second() begin GlobalLanguage(-5); end;
}
codeunit 50209 "SK C Reader"
{
    Subtype = Test;
    [Test] procedure WrittenAfterARefusedStep() var W: Record "SK Written Refused"; begin if not W.IsEmpty() then Error('rows'); end;
}

// BC renames the parent, and with it the field of the child.
codeunit 50210 "SK D Parent And Child"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;
    [Test]
    procedure Inserts()
    var
        P: Record "SK Parent";
        C: Record "SK Child";
        PT: Record "SK Parent Tests";
        CT: Record "SK Child Tests";
    begin
        P.K := 'A';
        P.Insert();
        C.K := 'C';
        C.Parent := 'A';
        C.Insert();
        PT.K := 'A';
        PT.Insert();
        CT.K := 'C';
        CT.Parent := 'A';
        CT.Insert();
    end;
}
codeunit 50211 "SK D Renames In OnRun"
{
    Subtype = Test;
    trigger OnRun()
    var
        P: Record "SK Parent";
    begin
        GlobalLanguage(-5);
        P.Get('A');
        P.Rename('N');
    end;
    [Test] procedure Nothing() begin end;
}
codeunit 50212 "SK D Reader"
{
    Subtype = Test;
    [Test] procedure ChildOfARenamedParent() var C: Record "SK Child"; begin C.Get('C'); if C.Parent <> 'A' then Error('renamed'); end;
}
// No test of this codeunit names the child table, so its reader keeps main's answer (issue 12194).
codeunit 50213 "SK D Renames In A Test"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    [Test] procedure Renames() var P: Record "SK Parent Tests"; begin GlobalLanguage(-5); P.Get('A'); P.Rename('N'); end;
}
codeunit 50214 "SK D Reader Tests"
{
    Subtype = Test;
    [Test] procedure ChildOfAParentRenamedInATest() var C: Record "SK Child Tests"; begin C.Get('C'); if C.Parent <> 'A' then Error('renamed'); end;
}

// Nothing above names this table.
codeunit 50215 "SK Quiet Reader"
{
    Subtype = Test;
    [Test] procedure ATableNothingWrites() var Q: Record "SK Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}
