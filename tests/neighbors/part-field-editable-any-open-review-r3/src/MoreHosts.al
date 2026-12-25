table 50460 "NB PFC Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Open; Boolean) { }
        field(3; Status; Option) { OptionMembers = Open,Released; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50461 "NB PFC Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Head; Code[10]) { }
        field(2; Quantity; Integer) { }
    }
    keys { key(PK; Head) { Clustered = true; } }
}

page 50460 "NB PFC Lines"
{
    PageType = ListPart;
    SourceTable = "NB PFC Line";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(Free; FreeValue) { ApplicationArea = All; } }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;

    var
        FreeValue: Integer;
}

page 50461 "NB PFC Line Card"
{
    PageType = CardPart;
    SourceTable = "NB PFC Line";
    layout
    {
        area(Content)
        {
            field(Quantity; Rec.Quantity) { ApplicationArea = All; }
            field(Free; FreeValue) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;

    var
        FreeValue: Integer;
}

page 50462 "NB PFC CLP"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50463 "NB PFC CCP"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50464 "NB PFC CUL"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50465 "NB PFC CSL"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(No; Shown) { ApplicationArea = All; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50466 "NB PFC CLM"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50467 "NB PFC CFF"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        if Rec.FindFirst() then;
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50468 "NB PFC DLP"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50469 "NB PFC DCP"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Line Card") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50470 "NB PFC DUL"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50471 "NB PFC DSL"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(No; Shown) { ApplicationArea = All; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50472 "NB PFC DLM"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

page 50473 "NB PFC DFF"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB PFC Head";

    layout
    {
        area(Content)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
            part(EdTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = true; }
            part(EdFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = false; }
            part(EdRowTrue; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Rec.Open; }
            part(EdRowFalse; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = (Rec.Status = Rec.Status::Open) or Forced; }
            part(EdLater; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = Forced; }
            part(EdToggle; "NB PFC Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = not Forced; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Forced := not Forced;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        if Rec.FindFirst() then;
    end;

    var
        Forced: Boolean;
        Shown: Code[10];
}

codeunit 50460 "NB PFC Opens Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Reads: Text;
        Ctl: Text;

    local procedure Initialize(Lines: Integer; NewCtl: Text)
    var
        Head: Record "NB PFC Head";
        Line: Record "NB PFC Line";
        I: Integer;
    begin
        Head.DeleteAll(false);
        Line.DeleteAll(false);
        if Lines = 0 then begin
            Line.Head := 'H1';
            Line.Insert(false);
        end;
        for I := 1 to Lines do begin
            Head."No." := 'H' + Format(I);
            Head.Open := true;
            Head.Status := Head.Status::Released;
            Head.Insert(false);
            if I <= Lines then begin
                Line.Head := Head."No.";
                Line.Quantity := I;
                Line.Insert(false);
            end;
        end;
        Reads := '';
        Ctl := NewCtl;
    end;

    local procedure Check(Want: Text)
    begin
        if Reads <> Want then
            Error('want <%1> got <%2>', Want, Reads);
    end;

    local procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    local procedure PartC(var Host: TestPage "NB PFC CLP")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'Toggle':
                Reads += YN(Host.EdToggle.Quantity.Editable()) + YN(Host.EdToggle.Free.Editable()) + '/' + YN(Host.EdToggle.Quantity.Enabled()) + YN(Host.EdToggle.Free.Enabled());
        end;
    end;

    local procedure UseC(var Host: TestPage "NB PFC CLP")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartC(Host);
        Host.Reopen.Invoke();
        Reads += ' one=';
        PartC(Host);
        Host.Reopen.Invoke();
        Reads += ' two=';
        PartC(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'Later':
                Reads += ' past=' + YN(Host.EdLater.Next());
            'Toggle':
                Reads += ' past=' + YN(Host.EdToggle.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalC(var Host: TestPage "NB PFC CLP")
    begin
        UseC(Host);
    end;

    [PageHandler]
    procedure HandleC(var Host: TestPage "NB PFC CLP")
    begin
        UseC(Host);
    end;

    local procedure PartD(var Host: TestPage "NB PFC DLP")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'Toggle':
                Reads += YN(Host.EdToggle.Quantity.Editable()) + YN(Host.EdToggle.Free.Editable()) + '/' + YN(Host.EdToggle.Quantity.Enabled()) + YN(Host.EdToggle.Free.Enabled());
        end;
    end;

    local procedure UseD(var Host: TestPage "NB PFC DLP")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartD(Host);
        Host.Reopen.Invoke();
        Reads += ' one=';
        PartD(Host);
        Host.Reopen.Invoke();
        Reads += ' two=';
        PartD(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'Later':
                Reads += ' past=' + YN(Host.EdLater.Next());
            'Toggle':
                Reads += ' past=' + YN(Host.EdToggle.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalD(var Host: TestPage "NB PFC DLP")
    begin
        UseD(Host);
    end;

    [PageHandler]
    procedure HandleD(var Host: TestPage "NB PFC DLP")
    begin
        UseD(Host);
    end;

    local procedure PartCCP(var Host: TestPage "NB PFC CCP")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'Toggle':
                Reads += YN(Host.EdToggle.Quantity.Editable()) + YN(Host.EdToggle.Free.Editable()) + '/' + YN(Host.EdToggle.Quantity.Enabled()) + YN(Host.EdToggle.Free.Enabled());
        end;
    end;

    local procedure UseCCP(var Host: TestPage "NB PFC CCP")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCCP(Host);
        Host.Reopen.Invoke();
        Reads += ' one=';
        PartCCP(Host);
        Host.Reopen.Invoke();
        Reads += ' two=';
        PartCCP(Host);
    end;

    [ModalPageHandler]
    procedure ModalCCP(var Host: TestPage "NB PFC CCP")
    begin
        UseCCP(Host);
    end;

    [PageHandler]
    procedure HandleCCP(var Host: TestPage "NB PFC CCP")
    begin
        UseCCP(Host);
    end;

    local procedure PartCUL(var Host: TestPage "NB PFC CUL")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'Toggle':
                Reads += YN(Host.EdToggle.Quantity.Editable()) + YN(Host.EdToggle.Free.Editable()) + '/' + YN(Host.EdToggle.Quantity.Enabled()) + YN(Host.EdToggle.Free.Enabled());
        end;
    end;

    local procedure UseCUL(var Host: TestPage "NB PFC CUL")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCUL(Host);
        Host.Reopen.Invoke();
        Reads += ' one=';
        PartCUL(Host);
        Host.Reopen.Invoke();
        Reads += ' two=';
        PartCUL(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'Later':
                Reads += ' past=' + YN(Host.EdLater.Next());
            'Toggle':
                Reads += ' past=' + YN(Host.EdToggle.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCUL(var Host: TestPage "NB PFC CUL")
    begin
        UseCUL(Host);
    end;

    [PageHandler]
    procedure HandleCUL(var Host: TestPage "NB PFC CUL")
    begin
        UseCUL(Host);
    end;

    local procedure PartCFF(var Host: TestPage "NB PFC CFF")
    begin
        case Ctl of
            'True':
                Reads += YN(Host.EdTrue.Quantity.Editable()) + YN(Host.EdTrue.Free.Editable()) + '/' + YN(Host.EdTrue.Quantity.Enabled()) + YN(Host.EdTrue.Free.Enabled());
            'False':
                Reads += YN(Host.EdFalse.Quantity.Editable()) + YN(Host.EdFalse.Free.Editable()) + '/' + YN(Host.EdFalse.Quantity.Enabled()) + YN(Host.EdFalse.Free.Enabled());
            'RowTrue':
                Reads += YN(Host.EdRowTrue.Quantity.Editable()) + YN(Host.EdRowTrue.Free.Editable()) + '/' + YN(Host.EdRowTrue.Quantity.Enabled()) + YN(Host.EdRowTrue.Free.Enabled());
            'RowFalse':
                Reads += YN(Host.EdRowFalse.Quantity.Editable()) + YN(Host.EdRowFalse.Free.Editable()) + '/' + YN(Host.EdRowFalse.Quantity.Enabled()) + YN(Host.EdRowFalse.Free.Enabled());
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'Toggle':
                Reads += YN(Host.EdToggle.Quantity.Editable()) + YN(Host.EdToggle.Free.Editable()) + '/' + YN(Host.EdToggle.Quantity.Enabled()) + YN(Host.EdToggle.Free.Enabled());
        end;
    end;

    local procedure UseCFF(var Host: TestPage "NB PFC CFF")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCFF(Host);
        Host.Reopen.Invoke();
        Reads += ' one=';
        PartCFF(Host);
        Host.Reopen.Invoke();
        Reads += ' two=';
        PartCFF(Host);
        case Ctl of
            'True':
                Reads += ' past=' + YN(Host.EdTrue.Next());
            'False':
                Reads += ' past=' + YN(Host.EdFalse.Next());
            'RowTrue':
                Reads += ' past=' + YN(Host.EdRowTrue.Next());
            'RowFalse':
                Reads += ' past=' + YN(Host.EdRowFalse.Next());
            'Later':
                Reads += ' past=' + YN(Host.EdLater.Next());
            'Toggle':
                Reads += ' past=' + YN(Host.EdToggle.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCFF(var Host: TestPage "NB PFC CFF")
    begin
        UseCFF(Host);
    end;

    [PageHandler]
    procedure HandleCFF(var Host: TestPage "NB PFC CFF")
    begin
        UseCFF(Host);
    end;

    local procedure PartCSL(var Host: TestPage "NB PFC CSL")
    begin
        case Ctl of
            'Later':
                Reads += YN(Host.EdLater.Quantity.Editable()) + YN(Host.EdLater.Free.Editable()) + '/' + YN(Host.EdLater.Quantity.Enabled()) + YN(Host.EdLater.Free.Enabled());
            'Toggle':
                Reads += YN(Host.EdToggle.Quantity.Editable()) + YN(Host.EdToggle.Free.Editable()) + '/' + YN(Host.EdToggle.Quantity.Enabled()) + YN(Host.EdToggle.Free.Enabled());
        end;
    end;

    local procedure UseCSL(var Host: TestPage "NB PFC CSL")
    begin
        Reads += 'row=' + Host.No.Value() + ' first=';
        PartCSL(Host);
        Host.Reopen.Invoke();
        Reads += ' one=';
        PartCSL(Host);
        Host.Reopen.Invoke();
        Reads += ' two=';
        PartCSL(Host);
        case Ctl of
            'Later':
                Reads += ' past=' + YN(Host.EdLater.Next());
            'Toggle':
                Reads += ' past=' + YN(Host.EdToggle.Next());
        end;
    end;

    [ModalPageHandler]
    procedure ModalCSL(var Host: TestPage "NB PFC CSL")
    begin
        UseCSL(Host);
    end;

    [PageHandler]
    procedure HandleCSL(var Host: TestPage "NB PFC CSL")
    begin
        UseCSL(Host);
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure RunModal_Later()
    begin
        Initialize(3, 'Later');
        Page.RunModal(Page::"NB PFC CLP");
        Check('row=H1 first=NN/YY one=YY/YY two=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure RunModal_Toggle()
    begin
        Initialize(3, 'Toggle');
        Page.RunModal(Page::"NB PFC CLP");
        Check('row=H1 first=NN/YY one=NN/YY two=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure NoHostRow_Later()
    begin
        Initialize(0, 'Later');
        Page.RunModal(Page::"NB PFC CLP");
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure NoHostRow_Toggle()
    begin
        Initialize(0, 'Toggle');
        Page.RunModal(Page::"NB PFC CLP");
        Check('row= first=NN/YY one=NN/YY two=YY/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalD')]
    procedure NoHostRow_Later_Doc()
    begin
        Initialize(0, 'Later');
        Page.RunModal(Page::"NB PFC DLP");
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=N');
    end;

    [Test]
    procedure NoHostRowOpenEdit_Later()
    var
        Host: TestPage "NB PFC CLP";
    begin
        Initialize(0, 'Later');
        Host.OpenEdit();
        UseC(Host);
        Host.Close();
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=N');
    end;

    [Test]
    procedure NoHostRowOpenEdit_Toggle()
    var
        Host: TestPage "NB PFC CLP";
    begin
        Initialize(0, 'Toggle');
        Host.OpenEdit();
        UseC(Host);
        Host.Close();
        Check('row= first=NN/YY one=NN/YY two=YY/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalCCP')]
    procedure NoHostRowCardPart_Later()
    begin
        Initialize(0, 'Later');
        Page.RunModal(Page::"NB PFC CCP");
        Check('row= first=NN/YY one=NY/YY two=NN/YY');
    end;

    [Test]
    [HandlerFunctions('ModalCUL')]
    procedure NoHostRowUnlinked_Later()
    begin
        Initialize(0, 'Later');
        Page.RunModal(Page::"NB PFC CUL");
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalC')]
    procedure NoHostRowLookup_True()
    begin
        Initialize(0, 'True');
        if Page.RunModal(Page::"NB PFC CLP") = Action::LookupOK then;
        Check('row= first=YY/YY one=YY/YY two=YY/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalCFF')]
    procedure FindFirst_RowTrue()
    begin
        Initialize(3, 'RowTrue');
        Page.RunModal(Page::"NB PFC CFF");
        Check('row=H1 first=YY/YY one=YY/YY two=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCFF')]
    procedure FindFirst_RowFalse()
    begin
        Initialize(3, 'RowFalse');
        Page.RunModal(Page::"NB PFC CFF");
        Check('row=H1 first=NN/YY one=YY/YY two=NN/YY past=N');
    end;

    [Test]
    procedure FindFirstOpenEdit_RowTrue()
    var
        Host: TestPage "NB PFC CFF";
    begin
        Initialize(3, 'RowTrue');
        Host.OpenEdit();
        UseCFF(Host);
        Host.Close();
        Check('row=H1 first=YY/YY one=YY/YY two=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCFF')]
    procedure FindFirstRec_RowTrue()
    var
        Head: Record "NB PFC Head";
    begin
        Initialize(3, 'RowTrue');
        Head.Get('H1');
        Page.RunModal(Page::"NB PFC CFF", Head);
        Check('row=H1 first=YY/YY one=YY/YY two=YY/YY past=Y');
    end;

    [Test]
    procedure New_Later()
    var
        Host: TestPage "NB PFC CLP";
    begin
        Initialize(3, 'Later');
        Host.OpenNew();
        UseC(Host);
        Host.Close();
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=N');
    end;

    [Test]
    procedure New_Toggle()
    var
        Host: TestPage "NB PFC CLP";
    begin
        Initialize(3, 'Toggle');
        Host.OpenNew();
        UseC(Host);
        Host.Close();
        Check('row= first=YY/YY one=NN/YY two=YY/YY past=N');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSource_Toggle()
    begin
        Initialize(3, 'Toggle');
        Page.RunModal(Page::"NB PFC CSL");
        Check('row= first=NN/YY one=NN/YY two=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('HandleCSL')]
    procedure NoSourceRun_Later()
    begin
        Initialize(3, 'Later');
        Page.Run(Page::"NB PFC CSL");
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('HandleCSL')]
    procedure NoSourceRun_Toggle()
    begin
        Initialize(3, 'Toggle');
        Page.Run(Page::"NB PFC CSL");
        Check('row= first=NN/YY one=NN/YY two=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSourceVariable_Later()
    var
        HostPage: Page "NB PFC CSL";
    begin
        Initialize(3, 'Later');
        HostPage.RunModal();
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSourceVariable_Toggle()
    var
        HostPage: Page "NB PFC CSL";
    begin
        Initialize(3, 'Toggle');
        HostPage.RunModal();
        Check('row= first=NN/YY one=NN/YY two=YY/YY past=Y');
    end;

    [Test]
    [HandlerFunctions('ModalCSL')]
    procedure NoSourceLookup_Later()
    begin
        Initialize(3, 'Later');
        if Page.RunModal(Page::"NB PFC CSL") = Action::LookupOK then;
        Check('row= first=NN/YY one=YY/YY two=NN/YY past=Y');
    end;
}
