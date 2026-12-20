package test;

import java.awt.BorderLayout;
import java.awt.FlowLayout;
import java.awt.GridLayout;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.net.Socket;
import java.util.ArrayList;
import java.util.List;
import javax.swing.BoxLayout;
import javax.swing.JButton;
import javax.swing.JCheckBox;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JOptionPane;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JTable;
import javax.swing.JTextArea;
import javax.swing.JTextField;
import javax.swing.SwingUtilities;
import javax.swing.table.DefaultTableModel;

public class client_liste extends JFrame {

    private final JTextField host_field = new JTextField("127.0.0.1");
    private final JTextField port_field = new JTextField("13000");
    private final JButton connect_button = new JButton("Connect");
    private final JButton disconnect_button = new JButton("Disconnect");
    private final JButton refresh_button = new JButton("OBTENIR_LISTE_CLIENTS");
    private final JLabel status_label = new JLabel("Disconnected");

    private final DefaultTableModel table_model = new DefaultTableModel(
            new Object[]{"ID", "Nom", "NIU", "Telephone", "Email", "Archive"}, 0
    );
    private final JTable client_table = new JTable(table_model);
    private final JButton edit_button = new JButton("Edit");
    private final JButton delete_button = new JButton("Delete");
    private final List<ClientRecord> clients = new ArrayList<>();

    private final JPanel edit_panel = new JPanel(new GridLayout(0, 2));
    private final JTextField edit_id_field = new JTextField();
    private final JTextField edit_nom_field = new JTextField();
    private final JTextField edit_niu_field = new JTextField();
    private final JTextField edit_tel_field = new JTextField();
    private final JTextField edit_email_field = new JTextField();
    private final JCheckBox edit_archive_check = new JCheckBox("Archive");

    private final JTextArea inserted_addrs_area = new JTextArea();
    private final JTextArea modified_addrs_area = new JTextArea();
    private final JTextField deleted_addr_ids_field = new JTextField();

    private final JButton fetch_one_button = new JButton("OBTENIR_CLIENT");
    private final JButton save_edit_button = new JButton("MODIFIER_CLIENT");
    private final JButton close_edit_button = new JButton("Close");

    private final JTextArea wire_log = new JTextArea();

    private Socket socket;
    private DataInputStream in;
    private DataOutputStream out;

    private static class ClientRecord {
        long id;
        String nom;
        String niu;
        String telephone;
        String courriel;
        boolean archive;

        ClientRecord(long id, String nom, String niu, String telephone, String courriel, boolean archive) {
            this.id = id;
            this.nom = nom;
            this.niu = niu;
            this.telephone = telephone;
            this.courriel = courriel;
            this.archive = archive;
        }
    }

    private static class ModifiedAddressPayload {
        final long id;
        final String value;

        ModifiedAddressPayload(long id, String value) {
            this.id = id;
            this.value = value;
        }
    }

    public client_liste() {
        super("Client List Test UI");
        build_ui();
        setSize(800, 600);
        wire_events();
    }

    private void build_ui() {
        JPanel conn_panel = new JPanel(new FlowLayout());
        conn_panel.add(new JLabel("Host"));
        conn_panel.add(host_field);
        conn_panel.add(new JLabel("Port"));
        conn_panel.add(port_field);
        conn_panel.add(connect_button);
        conn_panel.add(disconnect_button);
        conn_panel.add(refresh_button);
        conn_panel.add(status_label);

        JPanel action_panel = new JPanel(new FlowLayout());
        action_panel.add(edit_button);
        action_panel.add(delete_button);

        JPanel list_panel = new JPanel(new BorderLayout());
        list_panel.add(new JScrollPane(client_table), BorderLayout.CENTER);
        list_panel.add(action_panel, BorderLayout.SOUTH);

        edit_panel.add(new JLabel("ID"));
        edit_panel.add(edit_id_field);
        edit_panel.add(new JLabel("Nom"));
        edit_panel.add(edit_nom_field);
        edit_panel.add(new JLabel("NIU"));
        edit_panel.add(edit_niu_field);
        edit_panel.add(new JLabel("Telephone"));
        edit_panel.add(edit_tel_field);
        edit_panel.add(new JLabel("Email"));
        edit_panel.add(edit_email_field);
        edit_panel.add(new JLabel("Archive"));
        edit_panel.add(edit_archive_check);
        edit_panel.add(new JLabel("New Addrs (1 per line)"));
        edit_panel.add(new JScrollPane(inserted_addrs_area));
        edit_panel.add(new JLabel("Mod Addrs (id:addr per line)"));
        edit_panel.add(new JScrollPane(modified_addrs_area));
        edit_panel.add(new JLabel("Del Addr IDs (comma separated)"));
        edit_panel.add(deleted_addr_ids_field);
        edit_panel.add(fetch_one_button);
        edit_panel.add(save_edit_button);
        edit_panel.add(close_edit_button);
        edit_panel.add(new JLabel());

        JPanel center_panel = new JPanel();
        center_panel.setLayout(new BoxLayout(center_panel, BoxLayout.Y_AXIS));
        center_panel.add(list_panel);
        center_panel.add(edit_panel);

        setLayout(new BorderLayout());
        add(conn_panel, BorderLayout.NORTH);
        add(center_panel, BorderLayout.CENTER);
        add(new JScrollPane(wire_log), BorderLayout.SOUTH);
    }

    private void wire_events() {
        connect_button.addActionListener(e -> connect());
        disconnect_button.addActionListener(e -> disconnect(true));
        refresh_button.addActionListener(e -> fetch_clients());
        edit_button.addActionListener(e -> open_edit_panel());
        delete_button.addActionListener(e -> delete_selected_client());
        fetch_one_button.addActionListener(e -> fetch_single_client());
        save_edit_button.addActionListener(e -> modify_client());
        close_edit_button.addActionListener(e -> edit_panel.setVisible(false));

        addWindowListener(new WindowAdapter() {
            @Override
            public void windowClosing(WindowEvent e) {
                disconnect(true);
                dispose();
                System.exit(0);
            }
        });
    }

    private void log(String msg) {
        wire_log.append(msg + "\n");
    }

    private void connect() {
        try {
            disconnect(false);
            String host = host_field.getText().trim();
            int port = Integer.parseInt(port_field.getText().trim());
            socket = new Socket(host, port);
            in = new DataInputStream(socket.getInputStream());
            out = new DataOutputStream(socket.getOutputStream());
            status_label.setText("Connected");
            log("Connected to " + host + ":" + port);
            fetch_clients();
        } catch (Exception ex) {
            status_label.setText("Disconnected");
            log("Connect error: " + ex.getMessage());
            JOptionPane.showMessageDialog(this, ex.getMessage());
        }
    }

    private void disconnect(boolean send_deconnexion) {
        try {
            if (send_deconnexion && out != null && socket != null && !socket.isClosed()) {
                out.writeUTF("DECONNEXION");
                out.flush();
                log("Sent DECONNEXION");
            }
        } catch (IOException ignored) {
        }
        try {
            if (in != null) in.close();
        } catch (IOException ignored) {
        }
        try {
            if (out != null) out.close();
        } catch (IOException ignored) {
        }
        try {
            if (socket != null) socket.close();
        } catch (IOException ignored) {
        }
        in = null;
        out = null;
        socket = null;
        status_label.setText("Disconnected");
    }

    private void fetch_clients() {
        try {
            if (out == null || in == null) {
                JOptionPane.showMessageDialog(this, "Not connected");
                return;
            }
            out.writeUTF("OBTENIR_LISTE_CLIENTS");
            out.writeByte(0);
            out.writeUTF("");
            out.flush();

            byte status = in.readByte();
            long count = in.readLong();
            log("OBTENIR_LISTE_CLIENTS status=" + status + " count=" + count);

            clients.clear();
            for (long i = 0; i < count; i++) {
                String raw = in.readUTF();
                clients.add(parse_client(i + 1, raw));
            }
            refresh_table();
        } catch (Exception ex) {
            log("OBTENIR_LISTE_CLIENTS error: " + ex.getMessage());
            JOptionPane.showMessageDialog(this, ex.getMessage());
        }
    }

    private ClientRecord parse_client(long fallback_id, String raw) {
        String[] parts = raw.split("[|;]");
        try {
            if (parts.length >= 6) {
                return new ClientRecord(
                        Long.parseLong(parts[0].trim()),
                        parts[1].trim(),
                        parts[2].trim(),
                        parts[3].trim(),
                        parts[4].trim(),
                        Boolean.parseBoolean(parts[5].trim())
                );
            }
        } catch (NumberFormatException ignored) {
        }
        return new ClientRecord(fallback_id, raw, "", "", "", false);
    }

    private void refresh_table() {
        table_model.setRowCount(0);
        for (ClientRecord c : clients) {
            table_model.addRow(new Object[]{
                    c.id, c.nom, c.niu, c.telephone, c.courriel, c.archive
            });
        }
    }

    private void open_edit_panel() {
        int row = client_table.getSelectedRow();
        if (row < 0 || row >= clients.size()) {
            JOptionPane.showMessageDialog(this, "Select a row first");
            return;
        }
        ClientRecord rec = clients.get(row);
        edit_id_field.setText(String.valueOf(rec.id));
        edit_nom_field.setText(rec.nom);
        edit_niu_field.setText(rec.niu);
        edit_tel_field.setText(rec.telephone);
        edit_email_field.setText(rec.courriel);
        edit_archive_check.setSelected(rec.archive);
        inserted_addrs_area.setText("");
        modified_addrs_area.setText("");
        deleted_addr_ids_field.setText("");
        edit_panel.setVisible(true);
        revalidate();
    }

    private void fetch_single_client() {
        try {
            if (out == null || in == null) {
                JOptionPane.showMessageDialog(this, "Not connected");
                return;
            }
            long id = Long.parseLong(edit_id_field.getText().trim());
            out.writeUTF("OBTENIR_CLIENT");
            out.writeLong(id);
            out.flush();

            byte status = in.readByte();
            long returned_id = in.readLong();
            in.readByte();
            String nom = in.readUTF();
            String niu = in.readUTF();
            String tel = in.readUTF();
            String email = in.readUTF();
            boolean archive = in.readBoolean();

            long addr_count = in.readLong();
            List<String> addrs = new ArrayList<>();
            for (long i = 0; i < addr_count; i++) {
                long addr_id = in.readLong();
                String addr_val = in.readUTF();
                addrs.add(addr_id + ":" + addr_val);
            }
            log("OBTENIR_CLIENT status=" + status + " id=" + returned_id + " addrs=" + addr_count);

            edit_id_field.setText(String.valueOf(returned_id));
            edit_nom_field.setText(nom);
            edit_niu_field.setText(niu);
            edit_tel_field.setText(tel);
            edit_email_field.setText(email);
            edit_archive_check.setSelected(archive);
            modified_addrs_area.setText(String.join("\n", addrs));
        } catch (Exception ex) {
            log("OBTENIR_CLIENT error: " + ex.getMessage());
            JOptionPane.showMessageDialog(this, ex.getMessage());
        }
    }

    private List<String> get_inserted_addresses() {
        List<String> list = new ArrayList<>();
        for (String line : inserted_addrs_area.getText().split("\\R")) {
            if (!line.trim().isEmpty()) {
                list.add(line.trim());
            }
        }
        return list;
    }

    private List<ModifiedAddressPayload> get_modified_addresses() {
        List<ModifiedAddressPayload> list = new ArrayList<>();
        for (String line : modified_addrs_area.getText().split("\\R")) {
            String trimmed = line.trim();
            if (trimmed.isEmpty()) continue;
            int idx = trimmed.indexOf(':');
            long id = Long.parseLong(trimmed.substring(0, idx).trim());
            String val = trimmed.substring(idx + 1).trim();
            list.add(new ModifiedAddressPayload(id, val));
        }
        return list;
    }

    private List<Long> get_deleted_address_ids() {
        List<Long> list = new ArrayList<>();
        String raw = deleted_addr_ids_field.getText().trim();
        if (raw.isEmpty()) return list;
        for (String part : raw.split(",")) {
            if (!part.trim().isEmpty()) {
                list.add(Long.parseLong(part.trim()));
            }
        }
        return list;
    }

    private void modify_client() {
        try {
            if (out == null || in == null) {
                JOptionPane.showMessageDialog(this, "Not connected");
                return;
            }
            long id = Long.parseLong(edit_id_field.getText().trim());
            String nom = edit_nom_field.getText();
            String niu = edit_niu_field.getText();
            String tel = edit_tel_field.getText();
            String email = edit_email_field.getText();
            boolean archive = edit_archive_check.isSelected();

            List<String> ins_addrs = get_inserted_addresses();
            List<ModifiedAddressPayload> mod_addrs = get_modified_addresses();
            List<Long> del_addr_ids = get_deleted_address_ids();

            out.writeUTF("MODIFIER_CLIENT");
            out.writeLong(id);
            out.writeByte(0);
            out.writeUTF(nom);
            out.writeUTF(niu);
            out.writeUTF(tel);
            out.writeUTF(email);
            out.writeBoolean(archive);

            out.writeLong(ins_addrs.size());
            for (String s : ins_addrs) {
                out.writeUTF(s);
            }

            out.writeLong(mod_addrs.size());
            for (ModifiedAddressPayload m : mod_addrs) {
                out.writeLong(m.id);
                out.writeUTF(m.value);
            }

            out.writeLong(del_addr_ids.size());
            for (Long del_id : del_addr_ids) {
                out.writeLong(del_id);
            }
            out.flush();

            byte status = in.readByte();
            log("MODIFIER_CLIENT status=" + status);
            if (status == 1) {
                for (ClientRecord c : clients) {
                    if (c.id == id) {
                        c.nom = nom;
                        c.niu = niu;
                        c.telephone = tel;
                        c.courriel = email;
                        c.archive = archive;
                        break;
                    }
                }
                refresh_table();
            }
        } catch (Exception ex) {
            log("MODIFIER_CLIENT error: " + ex.getMessage());
            JOptionPane.showMessageDialog(this, ex.getMessage());
        }
    }

    private void delete_selected_client() {
        int row = client_table.getSelectedRow();
        if (row < 0 || row >= clients.size()) {
            JOptionPane.showMessageDialog(this, "Select a row first");
            return;
        }
        try {
            if (out == null || in == null) {
                JOptionPane.showMessageDialog(this, "Not connected");
                return;
            }
            ClientRecord rec = clients.get(row);
            out.writeUTF("SUPPRIMER_CLIENT");
            out.writeLong(rec.id);
            out.flush();

            byte status = in.readByte();
            log("SUPPRIMER_CLIENT status=" + status);
            if (status == 1) {
                clients.remove(row);
                refresh_table();
            }
        } catch (Exception ex) {
            log("SUPPRIMER_CLIENT error: " + ex.getMessage());
            JOptionPane.showMessageDialog(this, ex.getMessage());
        }
    }

    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> new client_liste().setVisible(true));
    }
}
