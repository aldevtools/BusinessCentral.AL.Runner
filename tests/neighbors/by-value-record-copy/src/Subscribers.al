codeunit 50110 "BVC Sub A"
{
    var
        Log: Codeunit "BVC Log";
        Turn: Codeunit "BVC Turn";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnStored', '', false, false)]
    local procedure HStored(Got: Record "BVC Row")
    begin
        Log.Add('s1', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnTemp', '', false, false)]
    local procedure HTemp(Got: Record "BVC Row" temporary)
    begin
        Log.Add('s1', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnDeclaredTemp', '', false, false)]
    local procedure HDeclaredTemp(Got: Record "BVC Row" temporary)
    begin
        Log.Add('ds1', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVarStored', '', false, false)]
    local procedure HVarStored(Got: Record "BVC Row")
    begin
        Log.Add('vs1', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVarTemp', '', false, false)]
    local procedure HVarTemp(Got: Record "BVC Row" temporary)
    begin
        Log.Add('vs1', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnBuffer', '', false, false)]
    local procedure HBuffer(Got: Record "BVC Buffer")
    begin
        Log.Add('s1', Log.DescribeBuffer(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnMode', '', false, false)]
    local procedure HMode(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Turn.Take(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnModeTemp', '', false, false)]
    local procedure HModeTemp(var Given: Record "BVC Row"; Got: Record "BVC Row" temporary)
    begin
        Turn.Take(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVariant', '', false, false)]
    local procedure HVariant(var Given: Record "BVC Row"; Got: Variant)
    begin
        Turn.TakeVariant(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnArray', '', false, false)]
    local procedure HArray(var Given: array[2] of Record "BVC Row"; Got: array[2] of Record "BVC Row")
    begin
        Log.Raw('got=' + Got[1].Txt + '/' + Got[2].Txt);
        Given[1].Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnIntArray', '', false, false)]
    local procedure HIntArray(var Given: array[2] of Integer; Got: array[2] of Integer)
    begin
        Log.Raw('got=' + Format(Got[1]) + '/' + Format(Got[2]));
        Given[1] += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnInt', '', false, false)]
    local procedure HInt(var Given: Integer; Got: Integer)
    begin
        Log.Raw('got=' + Format(Got));
        Given += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnText', '', false, false)]
    local procedure HText(var Given: Text; Got: Text)
    begin
        Log.Raw('got=' + Got);
        Given += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnIntVariant', '', false, false)]
    local procedure HIntVariant(var Given: Integer; Got: Variant)
    begin
        Log.Raw('got=' + Format(Got));
        Given += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnGotOnly', '', false, false)]
    local procedure HGotOnly(Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Log.HoldTxt(Log.HeldTxt() + '+');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnOwnCopy', '', false, false)]
    local procedure HOwnCopy(Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Got.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Sender", 'OnSender', '', false, false)]
    local procedure HSender(var sender: Codeunit "BVC Sender"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        sender.SetTxt(sender.GetTxt() + '+');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPair', '', false, false)]
    local procedure HPair(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairBusiness', '', false, false)]
    local procedure HPairBusiness(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairInternal', '', false, false)]
    local procedure HPairInternal(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairIsolated', '', false, false)]
    local procedure HPairIsolated(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairTemp', '', false, false)]
    local procedure HPairTemp(var Given: Record "BVC Row"; Got: Record "BVC Row" temporary)
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVC Row", 'OnTab', '', false, false)]
    local procedure HTab(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVC Report", 'OnRep', '', false, false)]
    local procedure HRep(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVC Page", 'OnPag', '', false, false)]
    local procedure HPag(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVarPublisher', '', false, false)]
    local procedure HVarPublisher(Given: Record "BVC Row")
    begin
        Log.Raw('got=' + Given.Txt);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVC Row", OnAfterModifyEvent, '', false, false)]
    local procedure HModify(Rec: Record "BVC Row"; RunTrigger: Boolean)
    begin
        Log.Raw('got=' + Rec.Txt);
    end;
}

codeunit 50111 "BVC Sub B"
{
    var
        Log: Codeunit "BVC Log";
        Turn: Codeunit "BVC Turn";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnStored', '', false, false)]
    local procedure HStored(Got: Record "BVC Row")
    begin
        Log.Add('s2', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnTemp', '', false, false)]
    local procedure HTemp(Got: Record "BVC Row" temporary)
    begin
        Log.Add('s2', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnDeclaredTemp', '', false, false)]
    local procedure HDeclaredTemp(Got: Record "BVC Row" temporary)
    begin
        Log.Add('ds2', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVarStored', '', false, false)]
    local procedure HVarStored(Got: Record "BVC Row")
    begin
        Log.Add('vs2', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVarTemp', '', false, false)]
    local procedure HVarTemp(Got: Record "BVC Row" temporary)
    begin
        Log.Add('vs2', Log.Describe(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnBuffer', '', false, false)]
    local procedure HBuffer(Got: Record "BVC Buffer")
    begin
        Log.Add('s2', Log.DescribeBuffer(Got));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnMode', '', false, false)]
    local procedure HMode(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Turn.Take(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnModeTemp', '', false, false)]
    local procedure HModeTemp(var Given: Record "BVC Row"; Got: Record "BVC Row" temporary)
    begin
        Turn.Take(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVariant', '', false, false)]
    local procedure HVariant(var Given: Record "BVC Row"; Got: Variant)
    begin
        Turn.TakeVariant(Given, Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnArray', '', false, false)]
    local procedure HArray(var Given: array[2] of Record "BVC Row"; Got: array[2] of Record "BVC Row")
    begin
        Log.Raw('got=' + Got[1].Txt + '/' + Got[2].Txt);
        Given[1].Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnIntArray', '', false, false)]
    local procedure HIntArray(var Given: array[2] of Integer; Got: array[2] of Integer)
    begin
        Log.Raw('got=' + Format(Got[1]) + '/' + Format(Got[2]));
        Given[1] += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnInt', '', false, false)]
    local procedure HInt(var Given: Integer; Got: Integer)
    begin
        Log.Raw('got=' + Format(Got));
        Given += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnText', '', false, false)]
    local procedure HText(var Given: Text; Got: Text)
    begin
        Log.Raw('got=' + Got);
        Given += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnIntVariant', '', false, false)]
    local procedure HIntVariant(var Given: Integer; Got: Variant)
    begin
        Log.Raw('got=' + Format(Got));
        Given += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnGotOnly', '', false, false)]
    local procedure HGotOnly(Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Log.HoldTxt(Log.HeldTxt() + '+');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnOwnCopy', '', false, false)]
    local procedure HOwnCopy(Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Got.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Sender", 'OnSender', '', false, false)]
    local procedure HSender(var sender: Codeunit "BVC Sender"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        sender.SetTxt(sender.GetTxt() + '+');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPair', '', false, false)]
    local procedure HPair(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairBusiness', '', false, false)]
    local procedure HPairBusiness(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairInternal', '', false, false)]
    local procedure HPairInternal(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairIsolated', '', false, false)]
    local procedure HPairIsolated(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairTemp', '', false, false)]
    local procedure HPairTemp(var Given: Record "BVC Row"; Got: Record "BVC Row" temporary)
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVC Row", 'OnTab', '', false, false)]
    local procedure HTab(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVC Report", 'OnRep', '', false, false)]
    local procedure HRep(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVC Page", 'OnPag', '', false, false)]
    local procedure HPag(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVarPublisher', '', false, false)]
    local procedure HVarPublisher(var Given: Record "BVC Row")
    begin
        Given.Txt += '+';
        Log.Raw('write');
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVC Row", OnAfterModifyEvent, '', false, false)]
    local procedure HModify(var Rec: Record "BVC Row"; RunTrigger: Boolean)
    begin
        Rec.Txt += '+';
        Log.Raw('write');
    end;
}

codeunit 50112 "BVC Sub C"
{
    var
        Log: Codeunit "BVC Log";
        Turn: Codeunit "BVC Turn";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPair', '', false, false)]
    local procedure HPair(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairBusiness', '', false, false)]
    local procedure HPairBusiness(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairInternal', '', false, false)]
    local procedure HPairInternal(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairIsolated', '', false, false)]
    local procedure HPairIsolated(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairTemp', '', false, false)]
    local procedure HPairTemp(var Given: Record "BVC Row"; Got: Record "BVC Row" temporary)
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVC Row", 'OnTab', '', false, false)]
    local procedure HTab(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVC Report", 'OnRep', '', false, false)]
    local procedure HRep(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVC Page", 'OnPag', '', false, false)]
    local procedure HPag(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnVarPublisher', '', false, false)]
    local procedure HVarPublisher(Given: Record "BVC Row")
    begin
        Log.Raw('got=' + Given.Txt);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BVC Row", OnAfterModifyEvent, '', false, false)]
    local procedure HModify(Rec: Record "BVC Row"; RunTrigger: Boolean)
    begin
        Log.Raw('got=' + Rec.Txt);
    end;
}

codeunit 50113 "BVC Manual"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "BVC Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Events", 'OnPairManual', '', false, false)]
    local procedure HPairManual(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Log.Raw('got=' + Got.Txt);
        Given.Txt += '+';
    end;
}

codeunit 50114 "BVC Turn"
{
    var
        Log: Codeunit "BVC Log";

    // The first turn changes the caller's record through the var parameter; each turn reads its by-value record.
    procedure Take(var Given: Record "BVC Row"; var Got: Record "BVC Row")
    begin
        if StrPos(Log.All(), 'one') = 0 then begin
            Log.Raw('one ' + Log.Describe(Got));
            Change(Given);
        end else
            Log.Raw('two ' + Log.Describe(Got));
    end;

    procedure TakeVariant(var Given: Record "BVC Row"; Got: Variant)
    var
        R: Record "BVC Row";
    begin
        R := Got;
        Log.Raw('got=' + R.Txt);
        Given.Txt += '+';
    end;

    local procedure Change(var Given: Record "BVC Row")
    var
        Other: Record "BVC Row";
        Company: Record Company;
    begin
        case Log.GetMode() of
            1:
                Given.Get(2);
            2:
                Clear(Given);
            3:
                begin
                    Other.Id := 9;
                    Other.Txt := 'other';
                    Given := Other;
                end;
            4:
                begin
                    Given.SetLoadFields(Qty);
                    Given.Get(2);
                end;
            5:
                begin
                    Given.SetAutoCalcFields(Total);
                    Given.Get(2);
                end;
            6:
                begin
                    Given.SetRange(Qty, 20);
                    Given.FilterGroup(2);
                    Given.SetRange(Id, 2);
                    Given.SetCurrentKey(Qty);
                    Given.Ascending(false);
                end;
            7:
                Given.ReadIsolation := IsolationLevel::UpdLock;
            8:
                begin
                    Company.SetFilter(Name, '<>%1', CompanyName());
                    Company.FindFirst();
                    Given.ChangeCompany(Company.Name);
                end;
            9:
                begin
                    Given.Mark(true);
                    Given.MarkedOnly(true);
                end;
            10:
                Given.TransferFields(Other);
            11:
                Given.Init();
            12:
                Given.CalcFields(Total);
            13:
                Given.Reset();
        end;
    end;
}
