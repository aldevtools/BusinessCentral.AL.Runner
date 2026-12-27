codeunit 50100 "NX Log"
{
    SingleInstance = true;

    var
        Text_: Text;

    procedure Add(Tag: Text; R: Text; X: Text)
    begin
        Text_ += Tag + ' ' + R + '/' + X + ';';
    end;

    procedure Clear_()
    begin
        Text_ := '';
    end;

    procedure Get(): Text
    begin
        exit(Text_);
    end;
}

tableextension 50101 "NX Dep Location" extends Location
{
    trigger OnBeforeInsert()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('D-BI', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;

    trigger OnAfterModify()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('D-AM', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;

    trigger OnDelete()
    var
        L: Codeunit "NX Log";
    begin
        L.Add('D-D', Rec.Code + Rec.Name, xRec.Code + xRec.Name);
    end;
}
