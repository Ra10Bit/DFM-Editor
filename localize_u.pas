unit localize_u;

{ Fixed English UI strings, embedded. No .lng files, no runtime
   localization. localizeControls is a no-op: captions live in the
   .lfm/.dfm files. }

interface

procedure localizeControls(form: TObject; langID: string);
function localizeString(value: string): string;

implementation

uses
  SysUtils;

const
  StrKeys: array[0..62] of string = (
    'Msg_ObjectExists',
    'Msg_Error',
    'Msg_NothingSelected',
    'Msg_TextNotFound',
    'Msg_NoSearchText',
    'Msg_NoOutput',
    'Msg_NoForms',
    'Msg_FailedToOpen',
    'Msg_ReservedWord',
    'Msg_WrongLength',
    'Msg_InvalidChar',
    'Msg_NoNewVersion',
    'Msg_GetVersionError',
    'Msg_PictureDataNotFound',
    'Msg_ComponentNotFound',
    'Msg_PropertyNotSupported',
    'Msg_UnknownProperty',
    'Msg_ErrorSettingProperty',
    'Msg_ErrorLoadingPackage',
    'Msg_PackageNotFound',
    'Msg_LazresNotFound',
    'Msg_Only10Packages',
    'Msg_TypeOrValue',
    'Msg_ValueMust',
    'Msg_ErrorWritingFile',
    'Msg_EmptyFields',
    'Msg_CannotLoad',
    'Msg_FunctionNotFound',
    'Msg_ConvertError',
    'Ask_Delete',
    'Ask_VisitWebpage',
    'Ask_DeleteObject',
    'Ask_DeleteProperty',
    'Ask_LoadCreate',
    'Ask_SaveChanges',
    'Ask_SureQuit',
    'Ask_Open',
    'Ask_ReportBug',
    'Ask_ReplaceProperty',
    'Cap_NewObject',
    'Cap_NewProperty',
    'Cap_EditObject',
    'Cap_EditProperty',
    'Cap_Unknown',
    'Cap_Error',
    'Cap_Question',
    'Cap_Line',
    'Cap_EntriesDeleted',
    'Cap_ChooseFolder',
    'Cap_AboutForm',
    'Cap_AddForm',
    'Cap_ChooseResForm',
    'Cap_InspectorForm',
    'Cap_MainForm',
    'Cap_OptionsForm',
    'Cap_PaletteForm',
    'Cap_Left',
    'Cap_Top',
    'Cap_Height',
    'Cap_Width',
    'Cap_PropName',
    'Cap_PropValue',
    'Msg_MustRestart'
  );
  StrValues: array[0..62] of string = (
    'Objectname already exists!',
    'Error',
    'Nothing selected!',
    'Text not found!',
    'No searchtext defined!',
    'No output generated!',
    'No forms found!',
    'Failed to open file!',
    'ID (%s) is internal used (keyword)',
    'ID (%s) has an invalid length'#13#10'IDs must be 2 to 63 characters long',
    'ID (%s) consists of invalid chars'#13#10'IDs must consist of'#13#10'  - letters (A-Z),'#13#10'  - numbers (0-9) and '#13#10'  - the underscore (_).'#13#10'Note that the first char must not be a number!',
    'You have the newest version (last: %s)',
    'Error getting versioninfo',
    'Picture.Data not found in target component',
    'Component ''%s'' not found',
    'property ''%s'' unsupported',
    'unknown property ''%s''',
    'error setting property ''%s''',
    'error while loading package ''%s''',
    'package ''%s'' not found',
    'lazres (%s) not found.'#13#10'lazres.exe is needed to convert lfm into lrs.'#13#10'You find the sourcecode of lazres in lazarus-dir'#9'ools.',
    'only 10 Packages allowed',
    'Please enter Type or Value!',
    '%s of %s must be at least %d!',
    'Error while writing to File.'#13#10'Please make sure you have the required rights and the file is not locked by another application.',
    'You must fill out field(s) ''%s''!',
    'cannot load'#13#10'%s!',
    'required function (%s) not found!',
    'convert error',
    'Really delete?',
    'New version available (%s).'#13#10#13#10'Do you want to visit the project-page to download it?',
    'Do you want to delete this Object (%s) with all sub-objects?',
    'Do you want to delete this property (%s)?',
    'This will recreate the tree with new dfm-data. Any changes after last saving will be lost. Do you want to do this?',
    'Save changes?',
    'All changes will be lost after last saving.'#13#10'Do you really want to close DFMEdit?',
    'Do you want to open the unit file?',
    'Do you want to report this bug?',
    '"Property exists. Do you want to change the existing with the new value?";',
    'create new object',
    'create new property',
    'edit object',
    'edit property',
    'unknown',
    'Error',
    'Question',
    'Line',
    '%d entries deleted',
    'please select a folder',
    'about-dialog',
    'edit-dialog',
    'choose-form',
    'inspector',
    'mainform',
    'preferences',
    'component-palette',
    'left',
    'top',
    'height',
    'width',
    'property',
    'value',
    'You must restart DFM-Editor to apply this setting'
  );

procedure localizeControls(form: TObject; langID: string);
begin
  // no-op: UI is fixed English, captions are in the .lfm/.dfm files
end;

function localizeString(value: string): string;
var
  i: integer;
begin
  for i := 0 to High(StrKeys) do
    if SameText(StrKeys[i], value) then
    begin
      Result := StrValues[i];
      Exit;
    end;
  Result := value;
end;

end.
