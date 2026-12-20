//Il s'agit ici de tester le composantes et les systemes relatifs a la gestion des devis et document derivatifs

package test;
import javax.swing.SwingUtilities;

import structure.Document;
import structure.Ligne;
import structure.Section;

import javax.swing.JFrame;
import javax.swing.JLabel;

import java.awt.Component;
import java.awt.Container;
import java.awt.Dimension;
import java.awt.LayoutManager;


public class devis{

    public static void main(){

        SwingUtilities.invokeLater( () -> {

            JFrame window = new JFrame();
            window.setDefaultCloseOperation( JFrame.EXIT_ON_CLOSE );
            window.setSize( 1280, 720 );

            window.getContentPane().setLayout( new Centreur() );

            Document a = new Document();
            a.ajouter_une_section( true );
            a.ajouter_une_section( false );

            window.getContentPane().add( a );

            window.setVisible( true );

        });

    }

}

class Centreur implements LayoutManager{

    @Override
    public void addLayoutComponent( String var1, Component var2){}

    public void removeLayoutComponent( Component var1 ){}

    public Dimension preferredLayoutSize( Container var1 ){ return new Dimension( 0, 0 ); };

    public Dimension minimumLayoutSize( Container var1 ){ return new Dimension( 0, 0 ); };

    public void layoutContainer( Container parent ){

        Component enfant = parent.getComponent( 0 );
        enfant.setBounds( 1280 / 2 - 1000 / 2, 720 / 2 - (int)enfant.getMinimumSize().getHeight() / 2, 1000, (int)enfant.getMinimumSize().getHeight() );

    };


}
