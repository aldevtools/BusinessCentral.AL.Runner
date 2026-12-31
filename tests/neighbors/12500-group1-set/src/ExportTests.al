// Review round 3: the set of views changes while an export runs (cells X_SVTag, X_Back, XN_SVTag, issue 12500).
table 79869 "NB G1 Export"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Bl; Blob) { }
    }
    keys { key(PK; Id) { } }
}

xmlport 79869 "NB G1 Export"
{
    Direction = Export;

    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB G1 Export")
            {
                fieldelement(Id; Row.Id) { }

                trigger OnAfterGetRecord()
                var
                    B: Record "NB G1 Export";
                    X: Record "NB G1 Export";
                begin
                    Rows += Format(Row.Id);
                    if Done then
                        exit;
                    Done := true;
                    B.FilterGroup(1);
                    if Mode = 'SetView' then
                        B.SetView('where(Tag=filter(2))')
                    else begin
                        X.FilterGroup(1);
                        X.SetRange(Id);
                        X.SetRange(Tag);
                    end;
                end;
            }
        }
    }

    var
        Rows: Text;
        Mode: Text;
        Done: Boolean;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure Exported(): Text
    begin
        exit(Rows);
    end;
}

codeunit 79869 "NB G1 Export Tests"
{
    Subtype = Test;

    [Test]
    procedure Export_ViewSetRewritten()
    var
        A: Record "NB G1 Export";
    begin
        Setup();
        ViewTag(A);
        Check(Export('SetView'), '1456');
    end;

    [Test]
    procedure Export_ViewSetTakenBack()
    var
        A: Record "NB G1 Export";
        C: Record "NB G1 Export";
    begin
        Setup();
        ViewTag(A);
        Check(Export('Back'), '123456');
        Check(Format(A.Count()), '6');
        Check(Format(C.Count()), '6');
    end;

    [Test]
    procedure Export_ViewSetMadeByTrigger()
    begin
        Setup();
        Check(Export('SetView'), '1456');
    end;

    local procedure Setup()
    var
        R: Record "NB G1 Export";
        I: Integer;
    begin
        R.FilterGroup(1);
        R.SetRange(Id);
        R.SetRange(Tag);
        R.FilterGroup(0);
        R.DeleteAll();
        for I := 1 to 6 do begin
            R.Id := I;
            R.Tag := 1 + (I - 1) div 3;
            R.Insert();
        end;
    end;

    local procedure ViewTag(var A: Record "NB G1 Export")
    begin
        A.FilterGroup(1);
        A.SetView('where(Tag=filter(1))');
        A.FilterGroup(0);
    end;

    local procedure Export(Mode: Text): Text
    var
        Target: Record "NB G1 Export" temporary;
        Port: XmlPort "NB G1 Export";
        O: OutStream;
    begin
        Target.Bl.CreateOutStream(O);
        Port.SetMode(Mode);
        Port.SetDestination(O);
        Port.Export();
        exit(Port.Exported());
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;
}
