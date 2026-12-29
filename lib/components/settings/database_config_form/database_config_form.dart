import 'package:expense_manager/components/settings/database_config_form/constants.dart';
import 'package:expense_manager/components/form_helpers/form_dropdown.dart';
import 'package:expense_manager/components/form_helpers/form_field.dart';
import 'package:expense_manager/utils/database_config_store/database_config_store.dart';
import 'package:expense_manager/utils/database_manager/database_manager.dart';
import 'package:expense_manager/utils/logger/logger.dart';
import 'package:expense_manager/utils/snackbar/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DatabaseConfigForm extends StatefulWidget {
  const DatabaseConfigForm({super.key});

  @override
  State<StatefulWidget> createState() => _DatabaseConfigFormState();
}

class _DatabaseConfigFormState extends State<DatabaseConfigForm> {
  // Create a global key that uniquely identifies the Form widget
  // and allows validation of the form.
  //
  // Note: This is a GlobalKey<FormState>,
  // not a GlobalKey<MyCustomFormState>.
  final _formKey = GlobalKey<FormState>();
  var isSubmitting = false;
  var isLoadingConfig = true;
  var dbConfigStore = DatabaseConfigStore();
  Map<String, TextEditingController> formControllerMap = {
    hostTextFormFieldLabel: TextEditingController(),
    portTextFormFieldLabel: TextEditingController(),
    nameTextFormFieldLabel: TextEditingController(),
    usernameTextFormFieldLabel: TextEditingController(),
    passwordTextFormFieldLabel: TextEditingController(),
    sslModeDropdownFieldLabel: TextEditingController(),
  };
  var configToFieldMap = {
    DatabaseConfigStore.dbHostKey: hostTextFormFieldLabel,
    DatabaseConfigStore.dbPortKey: portTextFormFieldLabel,
    DatabaseConfigStore.dbNameKey: nameTextFormFieldLabel,
    DatabaseConfigStore.dbUsernameKey: usernameTextFormFieldLabel,
    DatabaseConfigStore.dbPasswordKey: passwordTextFormFieldLabel,
    DatabaseConfigStore.sslModeKey: sslModeDropdownFieldLabel,
  };

  @override
  void initState() {
    super.initState();
    loadConfig();
  }

  Future<void> loadConfig() async {
    for (var e in configToFieldMap.entries) {
      await dbConfigStore.getConfigValue(e.key).then((val) {
        if (val != null) {
          formControllerMap[e.value]?.text = val;
        }
      });
    }
    if (!mounted) return;
    setState(() {
      isLoadingConfig = false;
    });
  }

  Future<void> _submit() async {
    if (isSubmitting || !_formKey.currentState!.validate()) return;

    setState(() {
      isSubmitting = true;
    });

    var failureMessage = 'Failed to save config :(';
    try {
      for (final entry in configToFieldMap.entries) {
        await dbConfigStore.setConfigValue(
          entry.key,
          formControllerMap[entry.value]!.text,
        );
      }

      failureMessage = 'Failed to refresh DB connection :(';
      final dbConfig = await dbConfigStore.getDatabaseConfig();
      final connected = await DatabaseManager().connect(
        dbConfig.endpoint,
        dbConfig.connectionSettings,
      );
      if (!connected) {
        throw StateError('Database connection failed');
      }

      if (mounted) Navigator.pop(context);
    } catch (error) {
      logger.e(error);
      if (mounted) {
        showSnackBar(context, failureMessage, SnackBarColor.error);
      }
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  String? checkEmptyInput(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a value';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return isLoadingConfig || isSubmitting
        ? const Center(child: CircularProgressIndicator())
        : Scaffold(
            body: SafeArea(
            child: Scaffold(
              appBar: AppBar(title: const Text('Database Configuration')),
              body: Padding(
                  padding: EdgeInsets.all(10),
                  child: SingleChildScrollView(
                      child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        CustomFormField(
                          keyboardType: TextInputType.text,
                          inputFormatter:
                              FilteringTextInputFormatter.singleLineFormatter,
                          controller:
                              formControllerMap[hostTextFormFieldLabel]!,
                          labelText: hostTextFormFieldLabel,
                          hintText: hostTextFormFieldHint,
                          validator: checkEmptyInput,
                        ),
                        const SizedBox(height: 35),
                        CustomFormField(
                          keyboardType: TextInputType.number,
                          inputFormatter:
                              FilteringTextInputFormatter.digitsOnly,
                          controller:
                              formControllerMap[portTextFormFieldLabel]!,
                          labelText: portTextFormFieldLabel,
                          hintText: portTextFormFieldHint,
                          validator: checkEmptyInput,
                        ),
                        const SizedBox(height: 35),
                        CustomFormField(
                          keyboardType: TextInputType.text,
                          inputFormatter:
                              FilteringTextInputFormatter.singleLineFormatter,
                          controller:
                              formControllerMap[nameTextFormFieldLabel]!,
                          labelText: nameTextFormFieldLabel,
                          hintText: nameTextFormFieldHint,
                          validator: checkEmptyInput,
                        ),
                        const SizedBox(height: 35),
                        CustomFormField(
                          keyboardType: TextInputType.text,
                          inputFormatter:
                              FilteringTextInputFormatter.singleLineFormatter,
                          controller:
                              formControllerMap[usernameTextFormFieldLabel]!,
                          labelText: usernameTextFormFieldLabel,
                          hintText: usernameTextFormFieldHint,
                          validator: checkEmptyInput,
                        ),
                        const SizedBox(height: 35),
                        CustomFormField(
                          keyboardType: TextInputType.text,
                          inputFormatter:
                              FilteringTextInputFormatter.singleLineFormatter,
                          controller:
                              formControllerMap[passwordTextFormFieldLabel]!,
                          labelText: passwordTextFormFieldLabel,
                          hintText: passwordTextFormFieldHint,
                          obscureText: true,
                          validator: checkEmptyInput,
                        ),
                        const SizedBox(height: 35),
                        CustomFormDropdown(
                          options: sslModeOptions,
                          labelText: sslModeDropdownFieldLabel,
                          controller:
                              formControllerMap[sslModeDropdownFieldLabel]!,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please select a value';
                            }
                            return null;
                          },
                          hintText: sslModeDropdownFieldHint,
                        ),
                      ],
                    ),
                  ))),
              bottomSheet: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 50),
                  backgroundColor: theme.colorScheme.inversePrimary,
                ),
                onPressed: _submit,
                child: Text(
                  'Submit',
                  style: TextStyle(color: theme.colorScheme.primary),
                ),
              ),
            ),
          ));
  }
}
