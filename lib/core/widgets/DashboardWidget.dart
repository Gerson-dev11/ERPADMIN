
import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/modules/dashboard/Dasboard.dart'; // Asegúrate que el import coincida con tu nombre de archivo
import 'package:frenzos/modules/inventario/View/Inventario.dart';
import 'package:flutter/material.dart';

class TabScreen extends StatefulWidget { // Renombrado de 'Tab' a 'TabScreen' para evitar conflictos con Widget Tab de Flutter
  const TabScreen({super.key});

  @override
  State<TabScreen> createState() => _TabScreenState();
}

class _TabScreenState extends State<TabScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          // 1. Sidebar de Navegación (Simulado con NavigationRail visualmente)
          _buildSidebar(),

          // 2. Área de Contenido Principal
          Expanded(
            child: Column(
              children: [
                // Header Global
                _buildHeader(),
                
                // Contenido cambiante
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    physics: const NeverScrollableScrollPhysics(), // Evita swipe en escritorio
                    children: [
                      const DashboardModule(), // Nuevo Dashboard
                      const InventorySearchTab(), // Inventario Renovado
                      _buildPlaceholder("Módulo Ventas (En construcción)"),
                      _buildPlaceholder("Módulo Hacienda (En construcción)"),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 80, // Sidebar colapsado estilo moderno
      color: Colors.white,
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Logo pequeño
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront, color: AppColors.primary),
          ),
          const SizedBox(height: 40),
          
          // Navegación Vertical usando Tabs rotados para simular Rail
          Expanded(
            child: RotatedBox(
              quarterTurns: 1, // Rotamos para que el TabBar funcione verticalmente (truco visual)
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: AppColors.primary,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                tabs: [
                  RotatedBox(quarterTurns: -1, child: _SidebarIcon(Icons.dashboard_rounded, "Inicio")),
                  RotatedBox(quarterTurns: -1, child: _SidebarIcon(Icons.inventory_2_rounded, "Stock")),
                  RotatedBox(quarterTurns: -1, child: _SidebarIcon(Icons.point_of_sale_rounded, "Ventas")),
                  RotatedBox(quarterTurns: -1, child: _SidebarIcon(Icons.account_balance_rounded, "MH")),
                ],
              ),
            ),
          ),
          
          // Botón de Salir
          IconButton(
            onPressed: () {}, 
            icon: const Icon(Icons.logout, color: AppColors.error),
            tooltip: "Cerrar Sesión",
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "FRENZOS",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: AppColors.textPrimary,
                  letterSpacing: 1,
                ),
              ),
              const Text(
                "Panel de Administración",
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications_none_rounded, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 12),
              const CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary,
                child: Text("A", style: TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(String text) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.construction, size: 48, color: AppColors.textSecondary.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(text, style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
        ],
      ),
    );
  }
}

class _SidebarIcon extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SidebarIcon(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Padding amplio para click fácil
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 24),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}