package test;

import javax.swing.BorderFactory;
import javax.swing.BoxLayout;
import javax.swing.JButton;
import javax.swing.JCheckBox;
import javax.swing.JComboBox;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JTable;
import javax.swing.JTextField;
import javax.swing.SwingUtilities;
import javax.swing.WindowConstants;
import javax.swing.table.DefaultTableModel;
import java.awt.BorderLayout;
import java.awt.Component;
import java.awt.Dimension;
import java.awt.FlowLayout;
import java.awt.GridBagConstraints;
import java.awt.GridBagLayout;
import java.awt.Insets;

public class client_edition extends JFrame {

    private final JTextField code_client_field = new JTextField(15);
    private final JComboBox<String> type_client_combo =
            new JComboBox<>(new String[]{"PARTICULIER", "ENTREPRISE", "ADMINISTRATION"});
    private final JTextField nom_client_field = new JTextField(25);
    private final JTextField niu_client_field = new JTextField(20);
    private final JTextField telephone_field = new JTextField(18);
    private final JTextField email_field = new JTextField(25);
    private final JCheckBox archive_checkbox = new JCheckBox("Client archivé");

    private final JComboBox<String> nature_adresse_combo =
            new JComboBox<>(new String[]{"FACTURATION", "CHANTIER / EXÉCUTION", "SIÈGE"});
    private final JTextField rue_field = new JTextField(22);
    private final JTextField quartier_field = new JTextField(20);
    private final JTextField ville_field = new JTextField(18);
    private final JTextField boite_postale_field = new JTextField(15);

    private final DefaultTableModel adresses_table_model = new DefaultTableModel(
            new Object[]{"Nature", "Rue", "Quartier", "Ville", "BP"}, 0
    );
    private final JTable adresses_table = new JTable(adresses_table_model);

    private final JButton ajouter_adresse_button = new JButton("Ajouter adresse");
    private final JButton retirer_adresse_button = new JButton("Retirer adresse");
    private final JButton enregistrer_button = new JButton("Enregistrer");
    private final JButton annuler_button = new JButton("Annuler");

    public client_edition() {

        super("Fiche Client — Création / Édition");
        setDefaultCloseOperation(WindowConstants.EXIT_ON_CLOSE);

        JPanel root = new JPanel(new BorderLayout(10, 10));
        root.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        JPanel centre_panel = new JPanel();
        centre_panel.setLayout(new BoxLayout(centre_panel, BoxLayout.Y_AXIS));
        centre_panel.add(build_client_info_panel());
        centre_panel.add(build_adresses_panel());

        root.add(centre_panel, BorderLayout.CENTER);
        root.add(build_actions_panel(), BorderLayout.SOUTH);

        populate_sample_preview();

        setContentPane(root);
        pack();
        setMinimumSize(new Dimension(640, 560));
        setLocationRelativeTo(null);
    }

    private JPanel build_client_info_panel() {
        JPanel panel = new JPanel(new GridBagLayout());
        panel.setBorder(BorderFactory.createTitledBorder("Informations client"));

        GridBagConstraints gbc = new GridBagConstraints();
        gbc.insets = new Insets(4, 6, 4, 6);
        gbc.anchor = GridBagConstraints.WEST;

        int row = 0;
        add_field_row(panel, gbc, row++, "Code client :", code_client_field);
        add_field_row(panel, gbc, row++, "Type client :", type_client_combo);
        add_field_row(panel, gbc, row++, "Nom client :", nom_client_field);
        add_field_row(panel, gbc, row++, "NIU client :", niu_client_field);
        add_field_row(panel, gbc, row++, "Téléphone :", telephone_field);
        add_field_row(panel, gbc, row++, "Email :", email_field);

        gbc.gridx = 1;
        gbc.gridy = row;
        gbc.fill = GridBagConstraints.NONE;
        gbc.weightx = 0;
        panel.add(archive_checkbox, gbc);

        return panel;
    }

    private JPanel build_adresses_panel() {
        JPanel panel = new JPanel(new BorderLayout(6, 6));
        panel.setBorder(BorderFactory.createTitledBorder("Adresses"));

        JPanel form_panel = new JPanel(new GridBagLayout());
        GridBagConstraints gbc = new GridBagConstraints();
        gbc.insets = new Insets(4, 6, 4, 6);
        gbc.anchor = GridBagConstraints.WEST;

        int row = 0;
        add_field_row(form_panel, gbc, row++, "Nature adresse :", nature_adresse_combo);
        add_field_row(form_panel, gbc, row++, "Rue :", rue_field);
        add_field_row(form_panel, gbc, row++, "Quartier :", quartier_field);
        add_field_row(form_panel, gbc, row++, "Ville :", ville_field);
        add_field_row(form_panel, gbc, row++, "Boîte postale :", boite_postale_field);

        JPanel adresse_buttons = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 0));
        adresse_buttons.add(ajouter_adresse_button);
        adresse_buttons.add(retirer_adresse_button);

        gbc.gridx = 1;
        gbc.gridy = row;
        gbc.fill = GridBagConstraints.NONE;
        gbc.weightx = 0;
        form_panel.add(adresse_buttons, gbc);

        JScrollPane table_scroll = new JScrollPane(adresses_table);
        table_scroll.setPreferredSize(new Dimension(560, 130));

        panel.add(form_panel, BorderLayout.NORTH);
        panel.add(table_scroll, BorderLayout.CENTER);

        return panel;
    }

    private JPanel build_actions_panel() {
        JPanel panel = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 4));
        panel.add(annuler_button);
        panel.add(enregistrer_button);
        return panel;
    }

    private void add_field_row(
            JPanel panel,
            GridBagConstraints gbc,
            int row,
            String label_text,
            Component component
    ) {
        gbc.gridx = 0;
        gbc.gridy = row;
        gbc.fill = GridBagConstraints.NONE;
        gbc.weightx = 0;
        panel.add(new JLabel(label_text), gbc);

        gbc.gridx = 1;
        gbc.gridy = row;
        gbc.fill = GridBagConstraints.HORIZONTAL;
        gbc.weightx = 1.0;
        panel.add(component, gbc);
    }

    private void populate_sample_preview() {
        code_client_field.setText("1010");
        type_client_combo.setSelectedItem("ENTREPRISE");
        nom_client_field.setText("Le Ghetto");
        niu_client_field.setText("yadad");
        telephone_field.setText("+237 6 99 00 11 22");
        email_field.setText("muda@muda.cm");

        adresses_table_model.addRow(new Object[]{
                "FACTURATION", "Rue 1.245", "Bastos", "Yaoundé", "BP 4120"
        });

    }

    public static void main(String[] args) {
        SwingUtilities.invokeLater( () -> new client_edition().setVisible( true ) );
    }
}
