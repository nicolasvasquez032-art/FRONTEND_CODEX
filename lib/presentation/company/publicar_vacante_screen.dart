import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../domain/entities/vacante.dart';
import '../shared/providers/vacantes_provider.dart';
import '../shared/widgets/colombia_location_picker.dart';

class PublicarVacanteScreen extends StatefulWidget {
  final VoidCallback? onPublished;
  final Vacante? vacanteEditar;
  const PublicarVacanteScreen({super.key, this.onPublished, this.vacanteEditar});

  static List<String> splitRequisitos(String raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final part in raw.split(RegExp(r'[,\n;•]+'))) {
      final cleaned = part.trim();
      if (cleaned.isNotEmpty && seen.add(cleaned.toLowerCase())) {
        result.add(cleaned);
      }
    }
    return result;
  }

  @override
  State<PublicarVacanteScreen> createState() => _PublicarVacanteScreenState();
}

class _PublicarVacanteScreenState extends State<PublicarVacanteScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  final _requisitosCtrl = TextEditingController();
  final _ubicacionCtrl = TextEditingController();
  final _salarioMinCtrl = TextEditingController();
  final _salarioMaxCtrl = TextEditingController();
  
  String _categoriaSeleccionada = 'Tecnología';
  String _monedaSeleccionada = 'COP';
  
  final List<String> _categorias = [
    'Tecnología', 'Diseño', 'Marketing', 'Ventas', 'Recursos Humanos', 'Finanzas', 'Otro'
  ];

  bool get _isEditing => widget.vacanteEditar != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.vacanteEditar;
    if (editing != null) {
      _tituloCtrl.text = editing.titulo;
      var rawDesc = editing.descripcion;
      final currencyMatch = RegExp(
        r'\n\n\*Salario expresado en (COP|USD|EUR|MXN)\*$',
      ).firstMatch(rawDesc);
      if (currencyMatch != null) {
        _monedaSeleccionada = currencyMatch.group(1) ?? 'COP';
        rawDesc = rawDesc.substring(0, currencyMatch.start);
      }
      _descripcionCtrl.text = rawDesc;
      _requisitosCtrl.text = editing.requisitos.join(', ');
      _ubicacionCtrl.text = editing.ubicacion;
      if (editing.categoria != null && _categorias.contains(editing.categoria)) {
        _categoriaSeleccionada = editing.categoria!;
      }
      if (editing.salarioMin != null) {
        _salarioMinCtrl.text = _formatThousands(editing.salarioMin!.round());
      }
      if (editing.salarioMax != null) {
        _salarioMaxCtrl.text = _formatThousands(editing.salarioMax!.round());
      }
    }
  }

  static String _formatThousands(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descripcionCtrl.dispose();
    _requisitosCtrl.dispose();
    _ubicacionCtrl.dispose();
    _salarioMinCtrl.dispose();
    _salarioMaxCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<VacantesProvider>();
    final descripcionFinal = _monedaSeleccionada == 'COP' 
        ? _descripcionCtrl.text.trim() 
        : '${_descripcionCtrl.text.trim()}\n\n*Salario expresado en $_monedaSeleccionada*';

    // El backend espera una lista de strings para requisitos
    final requisitosList = PublicarVacanteScreen.splitRequisitos(_requisitosCtrl.text);

    final salarioMin = double.tryParse(_salarioMinCtrl.text.replaceAll('.', ''));
    final salarioMax = double.tryParse(_salarioMaxCtrl.text.replaceAll('.', ''));

    final bool success;
    if (_isEditing) {
      success = await provider.actualizarVacante(
        id: widget.vacanteEditar!.id,
        titulo: _tituloCtrl.text.trim(),
        descripcion: descripcionFinal,
        requisitos: requisitosList,
        ubicacion: _ubicacionCtrl.text.trim(),
        categoria: _categoriaSeleccionada,
        salarioMin: salarioMin,
        salarioMax: salarioMax,
      );
    } else {
      success = await provider.publicarVacante(
        titulo: _tituloCtrl.text.trim(),
        descripcion: descripcionFinal,
        requisitos: requisitosList,
        ubicacion: _ubicacionCtrl.text.trim(),
        categoria: _categoriaSeleccionada,
        salarioMin: salarioMin,
        salarioMax: salarioMax,
      );
    }

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing ? '¡Vacante actualizada exitosamente!' : '¡Vacante publicada exitosamente!',
            ),
            backgroundColor: Colors.green,
          ),
        );
        if (_isEditing) {
          widget.onPublished?.call();
          Navigator.pop(context, true);
          return;
        }
        // Limpiar el formulario
        _formKey.currentState!.reset();
        _tituloCtrl.clear();
        _descripcionCtrl.clear();
        _requisitosCtrl.clear();
        _ubicacionCtrl.clear();
        _salarioMinCtrl.clear();
        _salarioMaxCtrl.clear();
        setState(() {
          _categoriaSeleccionada = 'Tecnología';
          _monedaSeleccionada = 'COP';
        });
        widget.onPublished?.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.error ?? 'Error al guardar la vacante')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<VacantesProvider>().loadingPub;

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Editar vacante' : 'Crear nueva vacante',
          style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800, fontSize: 20),
        ),
        backgroundColor: kBg,
        elevation: 0,
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Atrae al mejor talento completando este formulario con los detalles de la oferta.', style: TextStyle(color: kMuted, fontSize: 14)),
                const SizedBox(height: 24),
                
                _buildSectionTitle('Información Principal'),
                _buildField(
                  controller: _tituloCtrl,
                  label: 'Título de la vacante',
                  hint: 'Ej. Desarrollador Flutter Senior',
                  icon: Icons.work_outline,
                  validator: (v) => v!.isEmpty ? 'Requerido' : (v.length < 5 ? 'Mínimo 5 caracteres' : null),
                ),
                const SizedBox(height: 16),
                
                _buildDropdown(),
                const SizedBox(height: 16),
                
                _buildField(
                  controller: _ubicacionCtrl,
                  label: 'Ubicación',
                  hint: 'Selecciona la ciudad',
                  icon: Icons.location_on_outlined,
                  readOnly: true,
                  onTap: () async {
                    final result = await showColombiaLocationPicker(context);
                    if (result != null) {
                      _ubicacionCtrl.text = result;
                    }
                  },
                  validator: (v) => v!.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 24),
                
                _buildSectionTitle('Descripción del Puesto'),
                _buildField(
                  controller: _descripcionCtrl,
                  label: 'Descripción General',
                  hint: 'Explica las responsabilidades y objetivos del rol...',
                  icon: Icons.description_outlined,
                  maxLines: 4,
                  validator: (v) => v!.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 16),
                
                _buildField(
                  controller: _requisitosCtrl,
                  label: 'Requisitos técnicos y habilidades',
                  hint: 'Separa cada requisito con coma o salto de línea (ej. Python, SQL, FastAPI)',
                  icon: Icons.list_alt_outlined,
                  maxLines: 3,
                  validator: (v) => v!.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 24),

                _buildSectionTitle('Compensación (Opcional)'),
                _buildCurrencyDropdown(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildField(
                        controller: _salarioMinCtrl,
                        label: 'Salario Mínimo ($_monedaSeleccionada)',
                        hint: '0',
                        icon: Icons.attach_money,
                        keyboardType: TextInputType.number,
                        inputFormatters: [LengthLimitingTextInputFormatter(14), _CurrencyInputFormatter()],
                        validator: (v) => (v != null && v.length > 13) ? 'Cantidad máxima de caracteres' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildField(
                        controller: _salarioMaxCtrl,
                        label: 'Salario Máximo ($_monedaSeleccionada)',
                        hint: '0',
                        icon: Icons.attach_money,
                        keyboardType: TextInputType.number,
                        inputFormatters: [LengthLimitingTextInputFormatter(14), _CurrencyInputFormatter()],
                        validator: (v) => (v != null && v.length > 13) ? 'Cantidad máxima de caracteres' : null,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: loading ? null : kButtonGradient,
                      color: loading ? kLine : null,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: loading ? [] : [BoxShadow(color: kBlue.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                      onPressed: loading ? null : _submit,
                      child: loading 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: kBlue, strokeWidth: 2))
                        : Text(
                            _isEditing ? 'Guardar Cambios' : 'Publicar Vacante',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kNavy),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
    VoidCallback? onTap,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kMuted)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          readOnly: readOnly,
          onTap: onTap,
          style: const TextStyle(color: kNavy, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: maxLines == 1 ? Icon(icon, color: kMuted, size: 20) : null,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kBlue, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Categoría', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kMuted)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _categoriaSeleccionada,
          icon: const Icon(Icons.keyboard_arrow_down, color: kMuted),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.category_outlined, color: kMuted, size: 20),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kBlue, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          items: _categorias.map((String cat) {
            return DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(color: kNavy, fontSize: 14)));
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _categoriaSeleccionada = val);
          },
        ),
      ],
    );
  }

  Widget _buildCurrencyDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Moneda', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kMuted)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _monedaSeleccionada,
          icon: const Icon(Icons.keyboard_arrow_down, color: kMuted),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.monetization_on_outlined, color: kMuted, size: 20),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kBlue, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          items: ['COP', 'USD', 'EUR', 'MXN'].map((String currency) {
            return DropdownMenuItem(value: currency, child: Text(currency, style: const TextStyle(color: kNavy, fontSize: 14, fontWeight: FontWeight.w600)));
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _monedaSeleccionada = val);
          },
        ),
      ],
    );
  }
}

class _CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.selection.baseOffset == 0) {
      return newValue;
    }

    // Remueve todo lo que no sea número
    String newText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    int? value = int.tryParse(newText);
    
    if (value == null) return oldValue;

    // Agrega un punto cada 3 dígitos
    final formattedValue = value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.'
    );

    return newValue.copyWith(
      text: formattedValue,
      selection: TextSelection.collapsed(offset: formattedValue.length),
    );
  }
}
