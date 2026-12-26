// Record.CopyFilters and filter groups. Which groups come over, which group the target stands in afterwards, what is left of
// the target's own filters, and what a record copied to itself keeps.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copyfilters-method
// Scope: in-scope
// Fixtures used: Assert; own table 98403; test codeunit 98403
table 98403 "LT CFG Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; C; Integer) { }
        field(5; D; Integer) { }
        field(6; E; Integer) { }
        field(7; F; Integer) { }
        field(8; G; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 98403 "LT CFG Copy Filters Groups"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    [Test]
    procedure AllGroups_SourceIn0()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(0);
        T.Reset();
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(0, T.FilterGroup(), 'group of a target in 0');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 0');
        T.Reset();
        T.FilterGroup(2);
        T.CopyFilters(S);
        Assert.AreEqual(0, T.FilterGroup(), 'group of a target in 2');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 2');
        T.Reset();
        T.FilterGroup(5);
        T.CopyFilters(S);
        Assert.AreEqual(0, T.FilterGroup(), 'group of a target in 5');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 5');
        T.Reset();
        T.FilterGroup(-1);
        T.CopyFilters(S);
        Assert.AreEqual(0, T.FilterGroup(), 'group of a target in -1');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in -1');
    end;

    [Test]
    procedure AllGroups_SourceIn2()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(2);
        T.Reset();
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(2, T.FilterGroup(), 'group of a target in 0');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 0');
        T.Reset();
        T.FilterGroup(2);
        T.CopyFilters(S);
        Assert.AreEqual(2, T.FilterGroup(), 'group of a target in 2');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 2');
        T.Reset();
        T.FilterGroup(5);
        T.CopyFilters(S);
        Assert.AreEqual(2, T.FilterGroup(), 'group of a target in 5');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 5');
        T.Reset();
        T.FilterGroup(-1);
        T.CopyFilters(S);
        Assert.AreEqual(2, T.FilterGroup(), 'group of a target in -1');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in -1');
    end;

    [Test]
    procedure AllGroups_SourceIn4()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(4);
        T.Reset();
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(4, T.FilterGroup(), 'group of a target in 0');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 0');
        T.Reset();
        T.FilterGroup(2);
        T.CopyFilters(S);
        Assert.AreEqual(4, T.FilterGroup(), 'group of a target in 2');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 2');
        T.Reset();
        T.FilterGroup(5);
        T.CopyFilters(S);
        Assert.AreEqual(4, T.FilterGroup(), 'group of a target in 5');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 5');
        T.Reset();
        T.FilterGroup(-1);
        T.CopyFilters(S);
        Assert.AreEqual(4, T.FilterGroup(), 'group of a target in -1');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in -1');
    end;

    [Test]
    procedure AllGroups_SourceIn7()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(7);
        T.Reset();
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(7, T.FilterGroup(), 'group of a target in 0');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 0');
        T.Reset();
        T.FilterGroup(2);
        T.CopyFilters(S);
        Assert.AreEqual(7, T.FilterGroup(), 'group of a target in 2');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 2');
        T.Reset();
        T.FilterGroup(5);
        T.CopyFilters(S);
        Assert.AreEqual(7, T.FilterGroup(), 'group of a target in 5');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 5');
        T.Reset();
        T.FilterGroup(-1);
        T.CopyFilters(S);
        Assert.AreEqual(7, T.FilterGroup(), 'group of a target in -1');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in -1');
    end;

    [Test]
    procedure AllGroups_SourceIn10()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(10);
        T.Reset();
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(10, T.FilterGroup(), 'group of a target in 0');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 0');
        T.Reset();
        T.FilterGroup(2);
        T.CopyFilters(S);
        Assert.AreEqual(10, T.FilterGroup(), 'group of a target in 2');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 2');
        T.Reset();
        T.FilterGroup(5);
        T.CopyFilters(S);
        Assert.AreEqual(10, T.FilterGroup(), 'group of a target in 5');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 5');
        T.Reset();
        T.FilterGroup(-1);
        T.CopyFilters(S);
        Assert.AreEqual(10, T.FilterGroup(), 'group of a target in -1');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in -1');
    end;

    [Test]
    procedure AllGroups_SourceInMinus1()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(-1);
        T.Reset();
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(-1, T.FilterGroup(), 'group of a target in 0');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 0');
        T.Reset();
        T.FilterGroup(2);
        T.CopyFilters(S);
        Assert.AreEqual(-1, T.FilterGroup(), 'group of a target in 2');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 2');
        T.Reset();
        T.FilterGroup(5);
        T.CopyFilters(S);
        Assert.AreEqual(-1, T.FilterGroup(), 'group of a target in 5');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 5');
        T.Reset();
        T.FilterGroup(-1);
        T.CopyFilters(S);
        Assert.AreEqual(-1, T.FilterGroup(), 'group of a target in -1');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in -1');
    end;

    [Test]
    procedure AllGroups_SourceIn3()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(3);
        T.Reset();
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(3, T.FilterGroup(), 'group of a target in 0');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 0');
        T.Reset();
        T.FilterGroup(2);
        T.CopyFilters(S);
        Assert.AreEqual(3, T.FilterGroup(), 'group of a target in 2');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 2');
        T.Reset();
        T.FilterGroup(5);
        T.CopyFilters(S);
        Assert.AreEqual(3, T.FilterGroup(), 'group of a target in 5');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in 5');
        T.Reset();
        T.FilterGroup(-1);
        T.CopyFilters(S);
        Assert.AreEqual(3, T.FilterGroup(), 'group of a target in -1');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters of a target in -1');
    end;

    [Test]
    procedure TargetFiltersAreRemoved()
    var
        S, T: Record "LT CFG Row";
    begin
        S.Reset();
        T.Reset();
        S.SetRange(A, 1);
        S.FilterGroup(0);
        T.SetRange(G, 1);
        T.FilterGroup(2);
        T.SetRange(G, 2);
        T.FilterGroup(4);
        T.SetRange(A, 3);
        T.FilterGroup(-1);
        T.SetRange(G, 4);
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(0, T.FilterGroup(), 'group');
        Assert.AreEqual('0{A: 1}', Dump(T), 'filters');
        S.Reset();
        T.Reset();
        S.SetRange(A, 1);
        S.FilterGroup(2);
        T.SetRange(G, 1);
        T.FilterGroup(2);
        T.SetRange(G, 2);
        T.FilterGroup(4);
        T.SetRange(A, 3);
        T.FilterGroup(-1);
        T.SetRange(G, 4);
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual(2, T.FilterGroup(), 'group');
        Assert.AreEqual('0{A: 1}', Dump(T), 'filters');
    end;

    [Test]
    procedure UnfilteredSourceGivesItsGroup()
    var
        S, T: Record "LT CFG Row";
    begin
        S.FilterGroup(4);
        T.SetRange(A, 1);
        T.CopyFilters(S);
        Assert.AreEqual(4, T.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(T), 'filters');
    end;

    [Test]
    procedure GetFiltersReadsTheSourceGroup()
    var
        S, T: Record "LT CFG Row";
    begin
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(A, 2);
        S.SetRange(B, 5);
        T.CopyFilters(S);
        Assert.AreEqual('A: 2, B: 5', T.GetFilters(), 'GetFilters in the group the copy left');
        T.FilterGroup(0);
        Assert.AreEqual('A: 1', T.GetFilters(), 'GetFilters in group 0');
    end;

    [Test]
    procedure CopyToItself_In0()
    var
        S: Record "LT CFG Row";
    begin
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(0);
        S.CopyFilters(S);
        Assert.AreEqual(0, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(0);
        S.CopyFilters(S);
        Assert.AreEqual(0, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(0);
        S.CopyFilters(S);
        Assert.AreEqual(0, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
    end;

    [Test]
    procedure CopyToItself_In2()
    var
        S: Record "LT CFG Row";
    begin
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(2);
        S.CopyFilters(S);
        Assert.AreEqual(2, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.CopyFilters(S);
        Assert.AreEqual(2, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(2);
        S.CopyFilters(S);
        Assert.AreEqual(2, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
    end;

    [Test]
    procedure CopyToItself_In4()
    var
        S: Record "LT CFG Row";
    begin
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(4);
        S.CopyFilters(S);
        Assert.AreEqual(4, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(4);
        S.CopyFilters(S);
        Assert.AreEqual(4, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.CopyFilters(S);
        Assert.AreEqual(4, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
    end;

    [Test]
    procedure CopyToItself_InMinus1()
    var
        S: Record "LT CFG Row";
    begin
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(-1);
        S.CopyFilters(S);
        Assert.AreEqual(-1, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(-1);
        S.CopyFilters(S);
        Assert.AreEqual(-1, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(-1);
        S.CopyFilters(S);
        Assert.AreEqual(-1, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
    end;

    [Test]
    procedure CopyToItself_In3()
    var
        S: Record "LT CFG Row";
    begin
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(3);
        S.CopyFilters(S);
        Assert.AreEqual(3, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(3);
        S.CopyFilters(S);
        Assert.AreEqual(3, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
        S.Reset();
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(3);
        S.CopyFilters(S);
        Assert.AreEqual(3, S.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(S), 'no filter left');
    end;

    [Test]
    procedure TemporaryToStored()
    var
        TS: Record "LT CFG Row" temporary;
        T: Record "LT CFG Row";
    begin
        TS.Reset();
        TS.FilterGroup(0);
        TS.SetRange(A, 1);
        TS.FilterGroup(2);
        TS.SetRange(B, 2);
        TS.FilterGroup(4);
        TS.SetRange(C, 3);
        TS.FilterGroup(7);
        TS.SetRange(D, 4);
        TS.FilterGroup(10);
        TS.SetRange(E, 5);
        TS.FilterGroup(-1);
        TS.SetRange(F, 6);
        TS.FilterGroup(0);
        T.Reset();
        T.FilterGroup(4);
        T.CopyFilters(TS);
        Assert.AreEqual(0, T.FilterGroup(), 'group');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters');
        TS.Reset();
        TS.FilterGroup(0);
        TS.SetRange(A, 1);
        TS.FilterGroup(2);
        TS.SetRange(B, 2);
        TS.FilterGroup(4);
        TS.SetRange(C, 3);
        TS.FilterGroup(7);
        TS.SetRange(D, 4);
        TS.FilterGroup(10);
        TS.SetRange(E, 5);
        TS.FilterGroup(-1);
        TS.SetRange(F, 6);
        TS.FilterGroup(2);
        T.Reset();
        T.FilterGroup(4);
        T.CopyFilters(TS);
        Assert.AreEqual(2, T.FilterGroup(), 'group');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(T), 'filters');
    end;

    [Test]
    procedure StoredToTemporary()
    var
        S: Record "LT CFG Row";
        TT: Record "LT CFG Row" temporary;
    begin
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(0);
        TT.Reset();
        TT.FilterGroup(4);
        TT.CopyFilters(S);
        Assert.AreEqual(0, TT.FilterGroup(), 'group');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(TT), 'filters');
        S.Reset();
        S.FilterGroup(0);
        S.SetRange(A, 1);
        S.FilterGroup(2);
        S.SetRange(B, 2);
        S.FilterGroup(4);
        S.SetRange(C, 3);
        S.FilterGroup(7);
        S.SetRange(D, 4);
        S.FilterGroup(10);
        S.SetRange(E, 5);
        S.FilterGroup(-1);
        S.SetRange(F, 6);
        S.FilterGroup(2);
        TT.Reset();
        TT.FilterGroup(4);
        TT.CopyFilters(S);
        Assert.AreEqual(2, TT.FilterGroup(), 'group');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(TT), 'filters');
    end;

    [Test]
    procedure TemporaryToTemporary()
    var
        TS: Record "LT CFG Row" temporary;
        TT: Record "LT CFG Row" temporary;
    begin
        TS.Reset();
        TS.FilterGroup(0);
        TS.SetRange(A, 1);
        TS.FilterGroup(2);
        TS.SetRange(B, 2);
        TS.FilterGroup(4);
        TS.SetRange(C, 3);
        TS.FilterGroup(7);
        TS.SetRange(D, 4);
        TS.FilterGroup(10);
        TS.SetRange(E, 5);
        TS.FilterGroup(-1);
        TS.SetRange(F, 6);
        TS.FilterGroup(0);
        TT.Reset();
        TT.FilterGroup(4);
        TT.CopyFilters(TS);
        Assert.AreEqual(0, TT.FilterGroup(), 'group');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(TT), 'filters');
        TS.Reset();
        TS.FilterGroup(0);
        TS.SetRange(A, 1);
        TS.FilterGroup(2);
        TS.SetRange(B, 2);
        TS.FilterGroup(4);
        TS.SetRange(C, 3);
        TS.FilterGroup(7);
        TS.SetRange(D, 4);
        TS.FilterGroup(10);
        TS.SetRange(E, 5);
        TS.FilterGroup(-1);
        TS.SetRange(F, 6);
        TS.FilterGroup(2);
        TT.Reset();
        TT.FilterGroup(4);
        TT.CopyFilters(TS);
        Assert.AreEqual(2, TT.FilterGroup(), 'group');
        Assert.AreEqual('-1{F: 6} 0{A: 1} 2{B: 2} 4{C: 3} 7{D: 4} 10{E: 5}', Dump(TT), 'filters');
    end;

    [Test]
    procedure TemporaryToItself()
    var
        TS: Record "LT CFG Row" temporary;
    begin
        TS.Reset();
        TS.FilterGroup(0);
        TS.SetRange(A, 1);
        TS.FilterGroup(2);
        TS.SetRange(B, 2);
        TS.FilterGroup(4);
        TS.SetRange(C, 3);
        TS.FilterGroup(7);
        TS.SetRange(D, 4);
        TS.FilterGroup(10);
        TS.SetRange(E, 5);
        TS.FilterGroup(-1);
        TS.SetRange(F, 6);
        TS.FilterGroup(0);
        TS.CopyFilters(TS);
        Assert.AreEqual(0, TS.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(TS), 'filters');
        TS.Reset();
        TS.FilterGroup(0);
        TS.SetRange(A, 1);
        TS.FilterGroup(2);
        TS.SetRange(B, 2);
        TS.FilterGroup(4);
        TS.SetRange(C, 3);
        TS.FilterGroup(7);
        TS.SetRange(D, 4);
        TS.FilterGroup(10);
        TS.SetRange(E, 5);
        TS.FilterGroup(-1);
        TS.SetRange(F, 6);
        TS.FilterGroup(2);
        TS.CopyFilters(TS);
        Assert.AreEqual(2, TS.FilterGroup(), 'group');
        Assert.AreEqual('', Dump(TS), 'filters');
    end;

    local procedure Dump(var R: Record "LT CFG Row") Result: Text
    var
        Groups: List of [Integer];
        Current, G : Integer;
    begin
        Current := R.FilterGroup();
        Groups.Add(-1);
        Groups.Add(0);
        Groups.Add(2);
        Groups.Add(3);
        Groups.Add(4);
        Groups.Add(5);
        Groups.Add(7);
        Groups.Add(10);
        foreach G in Groups do begin
            R.FilterGroup(G);
            if R.GetFilters() <> '' then begin
                if Result <> '' then
                    Result += ' ';
                Result += Format(G) + '{' + R.GetFilters() + '}';
            end;
        end;
        R.FilterGroup(Current);
    end;
}
