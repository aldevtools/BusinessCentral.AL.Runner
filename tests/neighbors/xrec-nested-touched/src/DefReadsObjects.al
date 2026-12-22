table 50123 "LT XNM Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "LT XNM Log";
            begin
                Log.Read('V', Rec, xRec);
            end;
        }
        field(3; Qty; Integer) { Caption = 'Quantity Caption'; }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "LT XNM Log";
    begin
        Log.Read('TM', Rec, xRec);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";
    begin
        if Setup.Place() = 3 then begin
            case Setup.Method() of
                1:
                    Log.Answer(Rec.TableName());
                2:
                    Log.Answer(Rec.TableCaption());
                3:
                    Log.Answer(Format(Rec.FieldNo(Qty)));
                4:
                    Log.Answer(Rec.FieldName(Qty));
                5:
                    Log.Answer(Rec.FieldCaption(Qty));
                6:
                    Log.Answer(Format(Rec.IsTemporary()));
                7:
                    Log.Answer(Format(Rec.RecordId()));
                8:
                    Log.Answer(Format(Rec.HasFilter()));
                9:
                    Log.Answer(Rec.GetPosition(false));
            end;
            Rec.Val := 'mod';
            Log.Acted();
        end;
        if Setup.Reader() = 1 then
            Log.Read('T', Rec, xRec);
        if Log.HasActed() and (Setup.Place() = 3) then
            case Setup.Reader() of
                2:
                    Rec.ReadX('T');
                3:
                    begin
                        Log.Where('T');
                        Rec.Validate(Val);
                    end;
            end;
        if (Setup.Place() = 3) and (Setup.Reader() in [4, 5]) then begin
            Rec.Modify();
            Log.Note('T modified');
        end;
        if (Setup.Place() = 3) and (Setup.Reader() in [6, 7]) then begin
            Rec.Modify(true);
            Log.Note('T modified true');
        end;
        OnInsertCheck(Rec, xRec);
    end;

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "LT XNM Log";
    begin
        Log.Read('P' + Tag, Rec, xRec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnInsertCheck(var Row: Record "LT XNM Row"; xRow: Record "LT XNM Row")
    begin
    end;
}

tableextension 50124 "LT XNM Row Ext" extends "LT XNM Row"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";
    begin
        if Setup.Place() = 2 then begin
            case Setup.Method() of
                1:
                    Log.Answer(Rec.TableName());
                2:
                    Log.Answer(Rec.TableCaption());
                3:
                    Log.Answer(Format(Rec.FieldNo(Qty)));
                4:
                    Log.Answer(Rec.FieldName(Qty));
                5:
                    Log.Answer(Rec.FieldCaption(Qty));
                6:
                    Log.Answer(Format(Rec.IsTemporary()));
                7:
                    Log.Answer(Format(Rec.RecordId()));
                8:
                    Log.Answer(Format(Rec.HasFilter()));
                9:
                    Log.Answer(Rec.GetPosition(false));
            end;
            Rec.Val := 'mod';
            Log.Acted();
        end;
        if Setup.Reader() = 1 then
            Log.Read('EB', Rec, xRec);
        if Log.HasActed() and (Setup.Place() = 2) then
            case Setup.Reader() of
                2:
                    Rec.ReadX('EB');
                3:
                    begin
                        Log.Where('EB');
                        Rec.Validate(Val);
                    end;
            end;
        if (Setup.Place() = 2) and (Setup.Reader() in [4, 5]) then begin
            Rec.Modify();
            Log.Note('EB modified');
        end;
        if (Setup.Place() = 2) and (Setup.Reader() in [6, 7]) then begin
            Rec.Modify(true);
            Log.Note('EB modified true');
        end;
    end;

    trigger OnInsert()
    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";
    begin
        if Setup.Place() = 5 then begin
            case Setup.Method() of
                1:
                    Log.Answer(Rec.TableName());
                2:
                    Log.Answer(Rec.TableCaption());
                3:
                    Log.Answer(Format(Rec.FieldNo(Qty)));
                4:
                    Log.Answer(Rec.FieldName(Qty));
                5:
                    Log.Answer(Rec.FieldCaption(Qty));
                6:
                    Log.Answer(Format(Rec.IsTemporary()));
                7:
                    Log.Answer(Format(Rec.RecordId()));
                8:
                    Log.Answer(Format(Rec.HasFilter()));
                9:
                    Log.Answer(Rec.GetPosition(false));
            end;
            Rec.Val := 'mod';
            Log.Acted();
        end;
        if Setup.Reader() = 1 then
            Log.Read('E', Rec, xRec);
        if Log.HasActed() and (Setup.Place() = 5) then
            case Setup.Reader() of
                2:
                    Rec.ReadX('E');
                3:
                    begin
                        Log.Where('E');
                        Rec.Validate(Val);
                    end;
            end;
        if (Setup.Place() = 5) and (Setup.Reader() in [4, 5]) then begin
            Rec.Modify();
            Log.Note('E modified');
        end;
        if (Setup.Place() = 5) and (Setup.Reader() in [6, 7]) then begin
            Rec.Modify(true);
            Log.Note('E modified true');
        end;
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";
    begin
        if Setup.Reader() = 1 then
            Log.Read('EA', Rec, xRec);
        if Log.HasActed() and (Setup.Place() = 6) then
            case Setup.Reader() of
                2:
                    Rec.ReadX('EA');
                3:
                    begin
                        Log.Where('EA');
                        Rec.Validate(Val);
                    end;
            end;
        if (Setup.Place() = 6) and (Setup.Reader() in [4, 5]) then begin
            Rec.Modify();
            Log.Note('EA modified');
        end;
    end;

}

codeunit 50125 "LT XNM Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Point: Text;
        Done: Boolean;
        LastAnswer: Text;

    procedure Reset()
    begin
        Lines := '';
        Point := '';
        Done := false;
        LastAnswer := '';
    end;

    procedure Answer(NewAnswer: Text)
    begin
        LastAnswer := NewAnswer;
    end;

    procedure Acted()
    begin
        Done := true;
    end;

    procedure HasActed(): Boolean
    begin
        exit(Done);
    end;

    procedure Where(NewPoint: Text)
    begin
        Point := NewPoint;
    end;

    procedure Read(Tag: Text; R: Record "LT XNM Row"; X: Record "LT XNM Row")
    begin
        if Tag = 'V' then
            Tag := 'V' + Point;
        Lines += StrSubstNo('%1 X=%2/%3 R=%4/%5;', Tag, X.K, X.Val, R.K, R.Val);
    end;

    procedure Note(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;
}

codeunit 50126 "LT XNM Setup"
{
    SingleInstance = true;

    var
        APlace: Integer;
        AMethod: Integer;
        AReader: Integer;

    procedure Arm(NewPlace: Integer; NewMethod: Integer; NewReader: Integer)
    begin
        APlace := NewPlace;
        AMethod := NewMethod;
        AReader := NewReader;
    end;

    procedure Place(): Integer
    begin
        exit(APlace);
    end;

    procedure Method(): Integer
    begin
        exit(AMethod);
    end;

    procedure Reader(): Integer
    begin
        exit(AReader);
    end;

}

codeunit 50127 "LT XNM Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"LT XNM Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertEvent(var Rec: Record "LT XNM Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";
    begin
        if Setup.Place() = 0 then
            exit;
        if Setup.Place() = 1 then begin
            case Setup.Method() of
                1:
                    Log.Answer(Rec.TableName());
                2:
                    Log.Answer(Rec.TableCaption());
                3:
                    Log.Answer(Format(Rec.FieldNo(Qty)));
                4:
                    Log.Answer(Rec.FieldName(Qty));
                5:
                    Log.Answer(Rec.FieldCaption(Qty));
                6:
                    Log.Answer(Format(Rec.IsTemporary()));
                7:
                    Log.Answer(Format(Rec.RecordId()));
                8:
                    Log.Answer(Format(Rec.HasFilter()));
                9:
                    Log.Answer(Rec.GetPosition(false));
            end;
            Rec.Val := 'mod';
            Log.Acted();
        end;
        if Log.HasActed() and (Setup.Place() = 1) then
            case Setup.Reader() of
                2:
                    Rec.ReadX('SB');
                3:
                    begin
                        Log.Where('SB');
                        Rec.Validate(Val);
                    end;
            end;
        if (Setup.Place() = 1) and (Setup.Reader() in [4, 5]) then begin
            Rec.Modify();
            Log.Note('SB modified');
        end;
        if (Setup.Place() = 1) and (Setup.Reader() in [6, 7]) then begin
            Rec.Modify(true);
            Log.Note('SB modified true');
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XNM Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertEvent(var Rec: Record "LT XNM Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";
    begin
        if Setup.Place() = 0 then
            exit;
        if Setup.Place() = 7 then begin
            case Setup.Method() of
                1:
                    Log.Answer(Rec.TableName());
                2:
                    Log.Answer(Rec.TableCaption());
                3:
                    Log.Answer(Format(Rec.FieldNo(Qty)));
                4:
                    Log.Answer(Rec.FieldName(Qty));
                5:
                    Log.Answer(Rec.FieldCaption(Qty));
                6:
                    Log.Answer(Format(Rec.IsTemporary()));
                7:
                    Log.Answer(Format(Rec.RecordId()));
                8:
                    Log.Answer(Format(Rec.HasFilter()));
                9:
                    Log.Answer(Rec.GetPosition(false));
            end;
            Rec.Val := 'mod';
            Log.Acted();
        end;
        if Log.HasActed() and (Setup.Place() = 7) then
            case Setup.Reader() of
                2:
                    Rec.ReadX('SA');
                3:
                    begin
                        Log.Where('SA');
                        Rec.Validate(Val);
                    end;
            end;
        if (Setup.Place() = 7) and (Setup.Reader() in [4, 5]) then begin
            Rec.Modify();
            Log.Note('SA modified');
        end;
        if (Setup.Place() = 7) and (Setup.Reader() in [6, 7]) then begin
            Rec.Modify(true);
            Log.Note('SA modified true');
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XNM Row", 'OnInsertCheck', '', false, false)]
    local procedure OnInsertCheck(var Row: Record "LT XNM Row"; xRow: Record "LT XNM Row")
    var
        Log: Codeunit "LT XNM Log";
        Setup: Codeunit "LT XNM Setup";
    begin
        if Setup.Place() = 0 then
            exit;
        if Setup.Place() = 4 then begin
            case Setup.Method() of
                1:
                    Log.Answer(Row.TableName());
                2:
                    Log.Answer(Row.TableCaption());
                3:
                    Log.Answer(Format(Row.FieldNo(Qty)));
                4:
                    Log.Answer(Row.FieldName(Qty));
                5:
                    Log.Answer(Row.FieldCaption(Qty));
                6:
                    Log.Answer(Format(Row.IsTemporary()));
                7:
                    Log.Answer(Format(Row.RecordId()));
                8:
                    Log.Answer(Format(Row.HasFilter()));
                9:
                    Log.Answer(Row.GetPosition(false));
            end;
            Row.Val := 'mod';
            Log.Acted();
        end;
        if Setup.Reader() = 1 then
            Log.Read('I', Row, xRow);
        if Log.HasActed() and (Setup.Place() = 4) then
            case Setup.Reader() of
                2:
                    Row.ReadX('I');
                3:
                    begin
                        Log.Where('I');
                        Row.Validate(Val);
                    end;
            end;
        if (Setup.Place() = 4) and (Setup.Reader() in [4, 5]) then begin
            Row.Modify();
            Log.Note('I modified');
        end;
        if (Setup.Place() = 4) and (Setup.Reader() in [6, 7]) then begin
            Row.Modify(true);
            Log.Note('I modified true');
        end;
    end;

}
