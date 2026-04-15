import 'package:flutter/material.dart';

class SidebarShell extends StatelessWidget {
  const SidebarShell({
    super.key,
    required this.onOpenSettings,
    required this.onAddTask,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: Color(0xFF131B2E),
        border: Border(right: BorderSide(color: Color(0x222D3449))),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Voyager',
              style: TextStyle(
                color: Color(0xFFADC6FF),
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              'ENTERPRISE FLEET',
              style: TextStyle(
                color: Color(0xFF6C7794),
                fontSize: 10,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 22),
            NavTile(icon: Icons.grid_view_rounded, title: 'Projects', active: true),
            SizedBox(height: 6),
            NavTile(
              icon: Icons.tune_rounded,
              title: 'Settings',
              onTap: onOpenSettings,
            ),
            SizedBox(height: 6),
            NavTile(
              icon: Icons.add_task_rounded,
              title: 'Add Task',
              onTap: onAddTask,
            ),
            Spacer(),
            NavTile(icon: Icons.help_outline_rounded, title: 'Help'),
            SizedBox(height: 6),
            NavTile(icon: Icons.archive_outlined, title: 'Archive'),
            SizedBox(height: 14),
            _ProfileTile(),
          ],
        ),
      ),
    );
  }
}

class TopShell extends StatelessWidget {
  const TopShell({super.key, required this.onRefresh});

  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: const BoxDecoration(
        color: Color(0xAA0B1326),
        border: Border(bottom: BorderSide(color: Color(0x222D3449))),
      ),
      child: Row(
        children: [
          const Text(
            'Celestial Voyager',
            style: TextStyle(
              color: Color(0xFFADC6FF),
              fontWeight: FontWeight.w800,
              fontSize: 21,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Container(
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF060E20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const TextField(
                style: TextStyle(color: Color(0xFFDAE2FD), fontSize: 13),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Search mission control...',
                  hintStyle: TextStyle(color: Color(0xFF7F8AAA), fontSize: 13),
                  prefixIcon: Icon(Icons.search, color: Color(0xFF7F8AAA), size: 20),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          IconButton(
            onPressed: onRefresh,
            tooltip: 'Обновить',
            icon: const Icon(Icons.refresh, color: Color(0xFF8C919D)),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none, color: Color(0xFF8C919D)),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings_outlined, color: Color(0xFF8C919D)),
          ),
        ],
      ),
    );
  }
}

class BoardHeader extends StatelessWidget {
  const BoardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Interstellar Gateway',
                style: TextStyle(
                  color: Color(0xFFDAE2FD),
                  fontWeight: FontWeight.w800,
                  fontSize: 34,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Fleet optimization for Q4 exploration window.',
                style: TextStyle(color: Color(0xFF8C919D), fontSize: 13),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0x33006789),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text(
            'ACTIVE PHASE',
            style: TextStyle(
              color: Color(0xFF75D1FF),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }
}

class NavTile extends StatelessWidget {
  const NavTile({
    super.key,
    required this.icon,
    required this.title,
    this.active = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: active ? const Color(0x1AADC6FF) : Colors.transparent,
        border: active
            ? const Border(
                right: BorderSide(color: Color(0xFFADC6FF), width: 3),
              )
            : null,
      ),
      child: ListTile(
        onTap: onTap,
        dense: true,
        minLeadingWidth: 20,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        leading: Icon(icon, size: 18, color: active ? const Color(0xFFADC6FF) : const Color(0xFF7F8AAA)),
        title: Text(
          title,
          style: TextStyle(
            color: active ? const Color(0xFFADC6FF) : const Color(0xFF7F8AAA),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFF2D3449),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Icon(Icons.person, color: Color(0xFFADC6FF)),
        ),
        const SizedBox(width: 8),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Alex Mercer',
              style: TextStyle(
                color: Color(0xFFDAE2FD),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            Text(
              'Fleet Director',
              style: TextStyle(
                color: Color(0xFF7F8AAA),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
