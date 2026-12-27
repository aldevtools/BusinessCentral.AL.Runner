tableextension 50120 "NX One" extends Location
{
    trigger OnBeforeInsert()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('1-BI', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;

    trigger OnAfterModify()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('1-AM', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;

    trigger OnDelete()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('1-D', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;
}

tableextension 50121 "NX Two" extends Location
{
    trigger OnBeforeInsert()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('2-BI', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;

    trigger OnAfterModify()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('2-AM', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;

    trigger OnDelete()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('2-D', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;
}

// A table of the app under test with five extensions that declare no trigger: the table's OnInsert and a subscriber read xRec.
table 50122 "NX Table"
{
    fields
    {
        field(1; Code; Code[10]) { }
    }

    trigger OnInsert()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('T-I', Rec.Code, xRec.Code);
    end;
}

tableextension 50123 "NX T1" extends "NX Table" { fields { field(50123; F1; Integer) { } } }
tableextension 50124 "NX T2" extends "NX Table" { fields { field(50124; F2; Integer) { } } }
tableextension 50125 "NX T3" extends "NX Table" { fields { field(50125; F3; Integer) { } } }
tableextension 50126 "NX T4" extends "NX Table" { fields { field(50126; F4; Integer) { } } }
tableextension 50127 "NX T5" extends "NX Table" { fields { field(50127; F5; Integer) { } } }

codeunit 50128 "NX Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NX Table", OnAfterInsertEvent, '', false, false)]
    local procedure AfterInsert(var Rec: Record "NX Table"; var xRec: Record "NX Table")
    var
        L: Codeunit "NX Log";
    begin
        L.Add('S-AI', Rec.Code, xRec.Code);
    end;
}

codeunit 50129 "NX Tests"
{
    Subtype = Test;

    var
        L: Codeunit "NX Log";

    local procedure Seed(NewCode: Code[10])
    var
        Location: Record Location;
    begin
        Location.Code := NewCode;
        Location.Name := 'n';
        Location.Insert(false);
        L.Clear_();
    end;

    local procedure Expect(Expected: Text)
    begin
        if L.Get() <> Expected then
            Error('log: %1', L.Get());
    end;

    [Test]
    procedure Location_CardNew()
    var
        Card: TestPage "Location Card";
    begin
        L.Clear_();
        Card.OpenNew();
        Card.Code.SetValue('A');
        Card.Close();
        Expect('D-BI A/;1-BI A/;2-BI A/;');
    end;

    [Test]
    procedure Location_Insert()
    var
        Location: Record Location;
    begin
        L.Clear_();
        Location.Code := 'B';
        Location.Name := 'n';
        Location.Insert(true);
        Expect('D-BI Bn/Bn;1-BI Bn/Bn;2-BI Bn/Bn;');
    end;

    [Test]
    procedure Location_Modify()
    var
        Location: Record Location;
    begin
        Seed('C');
        Location.Get('C');
        Location.Name := 'm';
        Location.Modify(true);
        Expect('D-AM Cm/Cm;1-AM Cm/Cm;2-AM Cm/Cm;');
    end;

    [Test]
    procedure Location_Delete()
    var
        Location: Record Location;
    begin
        Seed('D');
        Location.Get('D');
        Location.Delete(true);
        Expect('D-D Dn/Dn;1-D Dn/Dn;2-D Dn/Dn;');
    end;

    [Test]
    procedure AppTable_FiveFieldExtensions_Insert()
    var
        Rec: Record "NX Table";
    begin
        L.Clear_();
        Rec.Code := 'E';
        Rec.Insert(true);
        Expect('T-I E/E;S-AI E/E;');
    end;
}
